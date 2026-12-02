# ==============================================================================
# TRƯỜNG ĐẠI HỌC BÁCH KHOA - ĐHQG TP.HCM
# KHOA KHOA HỌC & KỸ THUẬT MÁY TÍNH
# ------------------------------------------------------------------------------
# BÁO CÁO BÀI TẬP THỰC HÀNH KIẾN TRÚC MÁY TÍNH (CO2008) - HK261
# LAB 3: ADVANCED INSTRUCTIONS (FLOATING-POINT & FILE I/O)
# BÀI 1 (EXERCISE 1): GIẢI PHƯƠNG TRÌNH BẬC HAI SỐ THỰC DẤU PHẨY ĐỘNG
# ==============================================================================
# Thông tin sinh viên:
#   - Họ và tên:   Đào Duy Tùng
#   - MSSV:        2033364
#   - Lớp:         L01
# ==============================================================================
#
# YÊU CẦU ĐỀ BÀI (EXERCISE 1):
# Viết chương trình MIPS tìm nghiệm phương trình bậc hai:
#      ax^2 + bx + c = 0
# Trong đó a, b, c là các số thực dấu phẩy động (single-precision float).
# Kết quả xuất ra phải thuộc 1 trong 3 trường hợp:
#   1. Phương trình có 2 nghiệm phân biệt: in ra sau chuỗi "x1 = " và " and x2 = ".
#   2. Phương trình có 1 nghiệm (nghiệm kép): in ra sau chuỗi "There is one solution, x = ".
#   3. Phương trình vô nghiệm thực: in ra chuỗi "There is no real solution".
#
# Định dạng câu nhắc người dùng nhập:
#   "Please insert a: "
#   "Please insert b: "
#   "Please insert c: "
#
# Ví dụ từ đề bài:
#   - a = 1.2, b = 9.6, c = 1.0  => x1 = -7.8944 and x2 = -0.1056
#   - a = 2.4, b = -3.2, c = 3.1 => There is no real solution
#
# Ý TƯỞNG XỬ LÝ (SOLUTION IDEA):
# - Bước 1 (Nhập float): Đọc a, b, c bằng syscall 6 (lưu vào $f1, $f2, $f3).
# - Bước 2 (Xử lý suy biến a == 0): Dùng c.eq.s với 0.0; nếu a == 0 thì giải bậc nhất
#   bx + c = 0 (b = c = 0 -> vô số nghiệm; b = 0, c != 0 -> vô nghiệm; b != 0 -> x = -c/b).
# - Bước 3 (Tính Delta & giải bậc 2): Tính Delta = b^2 - 4ac và ngưỡng tương đối
#   tol = max(b^2, |4ac|) * 1e-6 (tránh sai với hệ số nhỏ):
#   + |Delta| <= tol -> nghiệm kép x = -b / (2a).
#   + Delta < 0      -> vô nghiệm thực.
#   + Delta > tol    -> dùng sqrt.s tính x1, x2 và hoán vị sao cho x1 <= x2.
# - Bước 4 (Xuất kết quả): Khử -0.0 thành +0.0 bằng c.eq.s rồi in qua syscall 2.
#
# ==============================================================================
# I. PHÂN TÍCH NGOẠI LỆ TOÀN DIỆN & CÁC TRƯỜNG HỢP BIÊN (EDGE CASES):
# ==============================================================================
# 1. Trường hợp a = 0 (Thoái hóa thành phương trình bậc nhất bx + c = 0):
#    - Nếu a = 0, mẫu số 2a = 0 gây lỗi ngoại lệ chia cho 0 (Divide by Zero).
#    - Giải pháp an toàn: Kiểm tra |a| < EPSILON (10^-6):
#        + Nếu b != 0: Phương trình có đúng 1 nghiệm x = -c / b.
#          Chương trình in ra: "There is one solution, x = " <x>.
#        + Nếu b = 0 và c = 0: 0x = 0 => Vô số nghiệm (Infinitely many solutions).
#        + Nếu b = 0 và c != 0: 0x + c = 0 => Vô nghiệm ("There is no real solution").
#
# 2. Trường hợp biệt thức Delta = b^2 - 4ac:
#    - Do sai số làm tròn số thực dấu phẩy động IEEE 754 (round-off error), Delta có thể
#      bị lệch một lượng vô cùng nhỏ (ví dụ 10^-7 thay vì đúng bằng 0).
#    - Giải pháp:
#        + So sánh Delta với hằng số sai số EPSILON (1e-6).
#        + Nếu Delta < -EPSILON: Vô nghiệm thực ("There is no real solution").
#        + Nếu |Delta| <= EPSILON: Nghiệm kép x = -b / (2a) ("There is one solution, x = ").
#        + Nếu Delta > EPSILON: Có 2 nghiệm thực phân biệt.
#
# 3. Chuẩn hóa thứ tự nghiệm x1 và x2:
#    - Tính x1 = (-b - sqrt(Delta)) / (2a) và x2 = (-b + sqrt(Delta)) / (2a).
#    - Nếu a < 0, mẫu 2a âm làm đổi chiều so sánh. Chương trình so sánh nếu x1 > x2
#      sẽ hoán vị để đảm bảo x1 luôn là nghiệm nhỏ hơn, đồng nhất với chuẩn toán học
#      và ví dụ mẫu của đề bài (x1 = -7.8944, x2 = -0.1056).
#
# ==============================================================================
# II. BẢNG BỘ TEST CASE KIỂM THỬ TOÀN DIỆN (TEST SUITE):
# ==============================================================================
# +-------+-----------------------------+-----------------------+------------------------------------------+
# | STT   | Mục đích kiểm thử           | Dữ liệu (a, b, c)     | Kết quả mong đợi (Expected Output)       |
# +-------+-----------------------------+-----------------------+------------------------------------------+
# | TC01  | Ví dụ mẫu 1 (2 nghiệm)      | 1.2, 9.6, 1.0         | x1 = -7.8944 and x2 = -0.1056            |
# | TC02  | Ví dụ mẫu 2 (Vô nghiệm)     | 2.4, -3.2, 3.1        | There is no real solution                |
# | TC03  | Nghiệm kép (Delta = 0)      | 1.0, -4.0, 4.0        | There is one solution, x = 2.0           |
# | TC04  | Hệ số a âm (2 nghiệm)       | -1.0, 5.0, -6.0       | x1 = 2.0 and x2 = 3.0                    |
# | TC05  | Ngoại lệ a = 0, b != 0      | 0.0, 2.0, -8.0        | There is one solution, x = 4.0           |
# | TC06  | Ngoại lệ a = 0, b = 0, c !=0| 0.0, 0.0, 5.0         | There is no real solution                |
# | TC07  | Ngoại lệ a = 0, b = 0, c = 0| 0.0, 0.0, 0.0         | Infinitely many solutions                |
# +-------+-----------------------------+-----------------------+------------------------------------------+
#
# ==============================================================================
# III. THIẾT KẾ ÁNH XẠ THANH GHI COP1 (FLOATING-POINT REGISTERS):
# ==============================================================================
#   - $f0 : Nhận giá trị nhập từ syscall 6
#   - $f1 : Hệ số a
#   - $f2 : Hệ số b
#   - $f3 : Hệ số c
#   - $f4 : Biệt thức Delta = b^2 - 4ac
#   - $f5 : sqrt(Delta)
#   - $f6 : -b
#   - $f7 : 2*a
#   - $f8 : Nghiệm x1
#   - $f9 : Nghiệm x2
#   - $f10: Hằng số 0.0
#   - $f11: Hằng số EPSILON (1e-6)
#   - $f12: Thanh ghi đối số in số thực (syscall 2)
# ==============================================================================

.data
    # Chuỗi câu nhắc người dùng
    prompt_a:       .asciiz "Please insert a: "
    prompt_b:       .asciiz "Please insert b: "
    prompt_c:       .asciiz "Please insert c: "

    # Chuỗi thông báo kết quả theo đúng quy chuẩn đề bài
    str_two_sol_1:  .asciiz "x1 = "
    str_two_sol_2:  .asciiz " and x2 = "
    str_one_sol:    .asciiz "There is one solution, x = "
    str_no_sol:     .asciiz "There is no real solution\n"
    str_inf_sol:    .asciiz "Infinitely many solutions\n"
    newline:        .asciiz "\n"

    # Hằng số số thực dấu phẩy động
    const_zero:     .float 0.0
    const_two:      .float 2.0
    const_four:     .float 4.0
    const_epsilon:  .float 0.000001
    const_neg_eps:  .float -0.000001

.text
.globl main

main:
    # --------------------------------------------------------------------------
    # 1. Nhập hệ số a từ người dùng
    # --------------------------------------------------------------------------
    li   $v0, 4
    la   $a0, prompt_a
    syscall

    li   $v0, 6                     # syscall 6: read_float -> $f0
    syscall
    mov.s $f1, $f0                  # $f1 = a

    # --------------------------------------------------------------------------
    # 2. Nhập hệ số b từ người dùng
    # --------------------------------------------------------------------------
    li   $v0, 4
    la   $a0, prompt_b
    syscall

    li   $v0, 6
    syscall
    mov.s $f2, $f0                  # $f2 = b

    # --------------------------------------------------------------------------
    # 3. Nhập hệ số c từ người dùng
    # --------------------------------------------------------------------------
    li   $v0, 4
    la   $a0, prompt_c
    syscall

    li   $v0, 6
    syscall
    mov.s $f3, $f0                  # $f3 = c

    # Nạp các hằng số kiểm tra ngoại lệ
    l.s  $f10, const_zero           # $f10 = 0.0
    l.s  $f11, const_epsilon        # $f11 = 1e-6
    l.s  $f13, const_neg_eps        # $f13 = -1e-6

    # --------------------------------------------------------------------------
    # 4. Kiểm tra ngoại lệ hệ số a = 0 (chính xác IEEE 754 cho cả +0.0 và -0.0)
    # --------------------------------------------------------------------------
    c.eq.s $f1, $f10                # Nếu a == 0.0
    bc1t handle_linear_equation     # Chuyển xử lý phương trình bậc nhất

    # --------------------------------------------------------------------------
    # 5. Tính biệt thức Delta = b^2 - 4ac và ngưỡng sai số tương đối
    # --------------------------------------------------------------------------
    mul.s $f4, $f2, $f2             # $f4 = b^2 (>= 0)
    l.s   $f14, const_four          # $f14 = 4.0
    mul.s $f14, $f14, $f1           # $f14 = 4 * a
    mul.s $f14, $f14, $f3           # $f14 = 4 * a * c

    # Tính ngưỡng tương đối: tol = max(b^2, |4ac|) * EPSILON (tránh sai với hệ số nhỏ)
    mov.s  $f17, $f4                # $f17 = b^2
    abs.s  $f18, $f14               # $f18 = |4ac|
    c.lt.s $f17, $f18               # Nếu b^2 < |4ac|
    bc1f   calc_delta_tol
    mov.s  $f17, $f18               # $f17 = max(b^2, |4ac|)
calc_delta_tol:
    mul.s  $f19, $f17, $f11         # $f19 = tol = max(b^2, |4ac|) * 1e-6

    sub.s $f4, $f4, $f14            # $f4 = Delta = b^2 - 4ac

    # Trường hợp 1: |Delta| <= tol => Nghiệm kép
    abs.s  $f21, $f4                # $f21 = |Delta|
    c.le.s $f21, $f19               # |Delta| <= tol
    bc1t   case_one_double_solution

    # Trường hợp 2: Delta < 0.0 => Vô nghiệm thực
    c.lt.s $f4, $f10
    bc1t   case_no_solution

    # Trường hợp 3: Delta > tol => 2 nghiệm thực phân biệt
    j    case_two_distinct_solutions

# ==============================================================================
# XỬ LÝ TRƯỜNG HỢP 1: VÔ NGHIỆM THỰC
# ==============================================================================
case_no_solution:
    li   $v0, 4
    la   $a0, str_no_sol
    syscall
    j    exit_program

# ==============================================================================
# XỬ LÝ TRƯỜNG HỢP 2: NGHIỆM KÉP (|Delta| <= tol)
# x = -b / (2a)
# ==============================================================================
case_one_double_solution:
    neg.s $f6, $f2                  # $f6 = -b
    l.s   $f15, const_two           # $f15 = 2.0
    mul.s $f7, $f15, $f1            # $f7 = 2 * a
    div.s $f8, $f6, $f7             # $f8 = x = -b / (2a)

    # Chuẩn hóa tránh in ra -0.0 (chỉ đổi đúng -0.0 thành +0.0, giữ nguyên nghiệm nhỏ)
    c.eq.s $f8, $f10
    bc1f   print_one_solution
    mov.s  $f8, $f10                # Đưa về +0.0 chuẩn xác

print_one_solution:
    li   $v0, 4
    la   $a0, str_one_sol
    syscall

    li   $v0, 2
    mov.s $f12, $f8
    syscall

    li   $v0, 4
    la   $a0, newline
    syscall
    j    exit_program

# ==============================================================================
# XỬ LÝ TRƯỜNG HỢP 3: CÓ 2 NGHIỆM THỰC PHÂN BIỆT
# x1 = (-b - sqrt(Delta)) / (2a)
# x2 = (-b + sqrt(Delta)) / (2a)
# ==============================================================================
case_two_distinct_solutions:
    sqrt.s $f5, $f4                 # $f5 = sqrt(Delta)
    neg.s  $f6, $f2                 # $f6 = -b
    l.s    $f15, const_two          # $f15 = 2.0
    mul.s  $f7, $f15, $f1           # $f7 = 2 * a

    # Tính x1 sơ bộ
    sub.s  $f8, $f6, $f5            # $f8 = -b - sqrt(Delta)
    div.s  $f8, $f8, $f7            # $f8 = x1 = (-b - sqrt(Delta)) / (2a)

    # Tính x2 sơ bộ
    add.s  $f9, $f6, $f5            # $f9 = -b + sqrt(Delta)
    div.s  $f9, $f9, $f7            # $f9 = x2 = (-b + sqrt(Delta)) / (2a)

    # Chuẩn hóa tránh in ra -0.0
    c.eq.s $f8, $f10
    bc1f   check_norm_x2
    mov.s  $f8, $f10

check_norm_x2:
    c.eq.s $f9, $f10
    bc1f   check_swap
    mov.s  $f9, $f10

check_swap:
    # Chuẩn hóa: Nếu x1 > x2 thì hoán vị để đảm bảo x1 <= x2
    c.lt.s $f9, $f8                 # Kiểm tra nếu x2 < x1
    bc1f   print_two_solutions
    # Hoán vị $f8 và $f9
    mov.s  $f16, $f8
    mov.s  $f8, $f9
    mov.s  $f9, $f16

print_two_solutions:
    # In "x1 = "
    li   $v0, 4
    la   $a0, str_two_sol_1
    syscall

    # In giá trị x1
    li   $v0, 2
    mov.s $f12, $f8
    syscall

    # In " and x2 = "
    li   $v0, 4
    la   $a0, str_two_sol_2
    syscall

    # In giá trị x2
    li   $v0, 2
    mov.s $f12, $f9
    syscall

    li   $v0, 4
    la   $a0, newline
    syscall
    j    exit_program

# ==============================================================================
# XỬ LÝ NGOẠI LỆ: a = 0 (PHƯƠNG TRÌNH THOÁI HÓA bx + c = 0)
# ==============================================================================
handle_linear_equation:
    c.eq.s $f2, $f10                # Nếu b == 0.0
    bc1t   handle_constant_equation

    # Trường hợp b != 0: bx + c = 0 => x = -c / b
    neg.s  $f23, $f3                # $f23 = -c
    div.s  $f8, $f23, $f2           # $f8 = x = -c / b

    # Chuẩn hóa tránh in ra -0.0
    c.eq.s $f8, $f10
    bc1f   print_linear_solution
    mov.s  $f8, $f10

print_linear_solution:
    li   $v0, 4
    la   $a0, str_one_sol
    syscall

    li   $v0, 2
    mov.s $f12, $f8
    syscall

    li   $v0, 4
    la   $a0, newline
    syscall
    j    exit_program

handle_constant_equation:
    # Lúc này a = 0 và b = 0 => phương trình c = 0
    c.eq.s $f3, $f10                # Nếu c == 0.0
    bc1t   case_infinite_solutions

    # a = 0, b = 0, c != 0 => Vô nghiệm
    j case_no_solution

case_infinite_solutions:
    li   $v0, 4
    la   $a0, str_inf_sol
    syscall
    j    exit_program

exit_program:
    li   $v0, 10                    # Syscall 10: Thoát chương trình sạch sẽ
    syscall
