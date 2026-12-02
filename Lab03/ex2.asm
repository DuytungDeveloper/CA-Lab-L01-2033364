# ==============================================================================
# TRƯỜNG ĐẠI HỌC BÁCH KHOA - ĐHQG TP.HCM
# KHOA KHOA HỌC & KỸ THUẬT MÁY TÍNH
# ------------------------------------------------------------------------------
# BÁO CÁO BÀI TẬP THỰC HÀNH KIẾN TRÚC MÁY TÍNH (CO2008) - HK261
# LAB 3: ADVANCED INSTRUCTIONS (FLOATING-POINT & FILE I/O)
# BÀI 2 (EXERCISE 2): TÍNH TÍCH PHÂN XÁC ĐỊNH BẰNG TẬP LỆNH SỐ THỰC DẤU PHẨY ĐỘNG
# ==============================================================================
# Thông tin sinh viên:
#   - Họ và tên:   Đào Duy Tùng
#   - MSSV:        2033364
#   - Lớp:         L01
# ==============================================================================
#
# YÊU CẦU ĐỀ BÀI (EXERCISE 2):
# Viết chương trình MIPS tính tích phân xác định sau:
#
#                 / u
#                |    a*x^6 + b*x^5 + c*x
#        f(x) =  |   --------------------- dx
#                |          d^4 + e^3
#               / v
#
# Trong đó u, v, a, b, c, d, và e là các số thực dấu phẩy động do người dùng nhập.
# Người dùng sẽ nhập các số thực dấu phẩy động sau các câu nhắc lệnh:
#   "Please insert u: "
#   "Please insert v: "
#   "Please insert a: "
#   "Please insert b: "
#   "Please insert c: "
#   "Please insert d: "
#   "Please insert e: "
#
# Ví dụ từ đề bài:
#   Khi người dùng nhập:
#     u = 1.0, v = 2.0, a = 3.0, b = 4.0, c = 5.0, d = 6.0, e = 7.0
#   Kết quả xuất ra màn hình là: -0.0634
#
# Ý TƯỞNG XỬ LÝ (SOLUTION IDEA):
# - Bước 1 (Nhập tham số): Đọc 7 số thực u, v, a, b, c, d, e (syscall 6 -> $f1..$f7).
# - Bước 2 (Tính mẫu số & chống chia 0): Tính D = d^4 + e^3 (tối ưu lũy thừa d^2->d^4,
#   e^2->e^3). Dùng ngưỡng tương đối |D| <= (d^4 + |e^3|) * 1e-6 để bắt lỗi chia 0
#   mà không báo lỗi oan với mẫu số nhỏ khác 0.
# - Bước 3 (Tính nguyên hàm P(x)): Gọi thủ tục con eval_antiderivative tính
#   P(x) = (a/7)*x^7 + (b/6)*x^6 + (c/2)*x^2 cho hai cận u và v (x^2->x^4->x^5->x^6->x^7).
# - Bước 4 (Kết quả): Tính (P(u) - P(v)) / D, khử -0.0 bằng c.eq.s và in (syscall 2).
#
# ==============================================================================
# I. PHÂN TÍCH TOÁN HỌC & BẮT NGOẠI LỆ TOÀN DIỆN (EDGE CASES):
# ==============================================================================
# 1. Khai triển giải tích tích phân:
#    Đặt mẫu số là hằng số: D = d^4 + e^3.
#    Nguyên hàm của tử số:
#        P(x) = (a/7)*x^7 + (b/6)*x^6 + (c/2)*x^2
#    Khi đó giá trị tích phân là:
#        f(x) = [P(u) - P(v)] / D
#             = [ ((a/7)*u^7 + (b/6)*u^6 + (c/2)*u^2) - ((a/7)*v^7 + (b/6)*v^6 + (c/2)*v^2) ] / (d^4 + e^3)
#
# 2. Xử lý ngoại lệ mẫu số triệt tiêu (Divide-by-Zero Exception):
#    - Khi d^4 + e^3 = 0 (ví dụ d = 0, e = 0, hoặc d = 2, e = -16^(1/3)), phép chia cho 0
#      sẽ gây lỗi phần cứng hoặc sinh giá trị NaN / Infinity.
#    - Giải pháp an toàn: Tính trước D = d^4 + e^3.
#      So sánh trị tuyệt đối |D| với ngưỡng sai số máy tính EPSILON (1e-6).
#      Nếu |D| < EPSILON, chương trình báo lỗi rõ ràng và dừng an toàn:
#      "Error: Denominator is zero (d^4 + e^3 = 0)! Division by zero is undefined.\n"
#
# 3. Trường hợp hai cận tích phân bằng nhau (u = v):
#    - Nếu u = v thì tích phân luôn có giá trị bằng 0.0.
#    - Thuật toán vẫn tính toán bình thường và cho kết quả chính xác 0.0.
#
# 4. Tối ưu hóa tính lũy thừa trên thanh ghi COP1:
#    - x^2 = x * x
#    - x^4 = x^2 * x^2
#    - x^5 = x^4 * x
#    - x^6 = x^5 * x
#    - x^7 = x^6 * x
#    - d^2 = d * d, d^4 = d^2 * d^2
#    - e^2 = e * e, e^3 = e^2 * e
#    Cách tính này chỉ tốn vài phép nhân `mul.s`, đạt độ chính xác cao và tốc độ tối ưu.
#
# ==============================================================================
# II. BẢNG BỘ TEST CASE KIỂM THỬ TOÀN DIỆN (TEST SUITE):
# ==============================================================================
# +-------+-----------------------------+------------------------------------+--------------------------------+
# | STT   | Mục đích kiểm thử           | Dữ liệu (u, v, a, b, c, d, e)      | Kết quả mong đợi               |
# +-------+-----------------------------+------------------------------------+--------------------------------+
# | TC01  | Ví dụ chuẩn đề bài          | u=1, v=2, a=3, b=4, c=5, d=6, e=7  | -0.0634                        |
# | TC02  | Cận u = v (Tích phân = 0)   | u=2, v=2, a=3, b=4, c=5, d=6, e=7  | 0.0                            |
# | TC03  | Hệ số triệt tiêu a=b=c=0    | u=1, v=2, a=0, b=0, c=0, d=1, e=1  | 0.0                            |
# | TC04  | Ngoại lệ chia cho 0 (D = 0) | u=1, v=2, a=3, b=4, c=5, d=0, e=0  | Error: Denominator is zero...  |
# | TC05  | Đảo cận tích phân           | u=2, v=1, a=3, b=4, c=5, d=6, e=7  | 0.0634                         |
# +-------+-----------------------------+------------------------------------+--------------------------------+
#
# ==============================================================================
# III. THIẾT KẾ ÁNH XẠ THANH GHI COP1:
# ==============================================================================
#   - $f1 : u (cận trên)
#   - $f2 : v (cận dưới)
#   - $f3 : a
#   - $f4 : b
#   - $f5 : c
#   - $f6 : d
#   - $f7 : e
#   - $f8 : Mẫu số D = d^4 + e^3
#   - $f9 : P(u)
#   - $f10: P(v)
#   - $f0 : Kết quả tích phân cuối cùng
#   - $f12: Chứa kết quả in ra màn hình (syscall 2)
# ==============================================================================

.data
    # Các câu nhắc nhập theo đúng quy chuẩn đề bài
    prompt_u:       .asciiz "Please insert u: "
    prompt_v:       .asciiz "Please insert v: "
    prompt_a:       .asciiz "Please insert a: "
    prompt_b:       .asciiz "Please insert b: "
    prompt_c:       .asciiz "Please insert c: "
    prompt_d:       .asciiz "Please insert d: "
    prompt_e:       .asciiz "Please insert e: "

    # Thông báo lỗi ngoại lệ chia cho 0
    err_div_zero:   .asciiz "Error: Denominator is zero (d^4 + e^3 = 0)! Division by zero is undefined.\n"
    newline:        .asciiz "\n"

    # Các hằng số số thực dấu phẩy động
    const_zero:     .float 0.0
    const_two:      .float 2.0
    const_six:      .float 6.0
    const_seven:    .float 7.0
    const_epsilon:  .float 0.000001

.text
.globl main

main:
    # --------------------------------------------------------------------------
    # 1. Nhập các tham số u, v, a, b, c, d, e từ bàn phím
    # --------------------------------------------------------------------------
    # Nhập u
    li   $v0, 4
    la   $a0, prompt_u
    syscall
    li   $v0, 6
    syscall
    mov.s $f1, $f0                  # $f1 = u

    # Nhập v
    li   $v0, 4
    la   $a0, prompt_v
    syscall
    li   $v0, 6
    syscall
    mov.s $f2, $f0                  # $f2 = v

    # Nhập a
    li   $v0, 4
    la   $a0, prompt_a
    syscall
    li   $v0, 6
    syscall
    mov.s $f3, $f0                  # $f3 = a

    # Nhập b
    li   $v0, 4
    la   $a0, prompt_b
    syscall
    li   $v0, 6
    syscall
    mov.s $f4, $f0                  # $f4 = b

    # Nhập c
    li   $v0, 4
    la   $a0, prompt_c
    syscall
    li   $v0, 6
    syscall
    mov.s $f5, $f0                  # $f5 = c

    # Nhập d
    li   $v0, 4
    la   $a0, prompt_d
    syscall
    li   $v0, 6
    syscall
    mov.s $f6, $f0                  # $f6 = d

    # Nhập e
    li   $v0, 4
    la   $a0, prompt_e
    syscall
    li   $v0, 6
    syscall
    mov.s $f7, $f0                  # $f7 = e

    # --------------------------------------------------------------------------
    # 2. Tính mẫu số D = d^4 + e^3 và kiểm tra ngoại lệ chia cho 0
    # --------------------------------------------------------------------------
    # Tính d^4
    mul.s $f13, $f6, $f6            # $f13 = d^2
    mul.s $f13, $f13, $f13          # $f13 = d^4

    # Tính e^3
    mul.s $f14, $f7, $f7            # $f14 = e^2
    mul.s $f14, $f14, $f7           # $f14 = e^3

    # D = d^4 + e^3
    add.s $f8, $f13, $f14           # $f8 = D = d^4 + e^3

    # Bắt ngoại lệ mẫu số bằng 0 bằng ngưỡng tương đối: |D| <= (d^4 + |e^3|) * EPSILON
    # Tránh báo lỗi oan khi d, e nhỏ (ví dụ d = 0.01, e = 0 => D = 1e-8 != 0)
    abs.s  $f15, $f8                # $f15 = |D|
    abs.s  $f17, $f14               # $f17 = |e^3|
    add.s  $f17, $f13, $f17         # $f17 = d^4 + |e^3|
    l.s    $f16, const_epsilon      # $f16 = 1e-6
    mul.s  $f17, $f17, $f16         # $f17 = tol = (d^4 + |e^3|) * 1e-6
    c.le.s $f15, $f17               # Nếu |D| <= tol (bao gồm cả D = 0 khi d = e = 0)
    bc1t   error_denominator_zero

    # --------------------------------------------------------------------------
    # 3. Tính giá trị nguyên hàm tại cận u: P(u)
    #    P(u) = (a/7)*u^7 + (b/6)*u^6 + (c/2)*u^2
    # --------------------------------------------------------------------------
    mov.s $f12, $f1                 # Truyền x = u vào $f12
    jal   eval_antiderivative       # Gọi thủ tục tính P(x)
    mov.s $f9, $f0                  # $f9 = P(u)

    # --------------------------------------------------------------------------
    # 4. Tính giá trị nguyên hàm tại cận v: P(v)
    #    P(v) = (a/7)*v^7 + (b/6)*v^6 + (c/2)*v^2
    # --------------------------------------------------------------------------
    mov.s $f12, $f2                 # Truyền x = v vào $f12
    jal   eval_antiderivative       # Gọi thủ tục tính P(x)
    mov.s $f10, $f0                 # $f10 = P(v)

    # --------------------------------------------------------------------------
    # 5. Tính giá trị tích phân: Result = [P(u) - P(v)] / D
    # --------------------------------------------------------------------------
    sub.s $f17, $f9, $f10           # $f17 = P(u) - P(v)
    div.s $f0, $f17, $f8            # $f0 = (P(u) - P(v)) / D

    # Chuẩn hóa chỉ khi kết quả đúng bằng -0.0 (giữ nguyên kết quả tích phân nhỏ hợp lệ)
    l.s    $f18, const_zero
    c.eq.s $f0, $f18
    bc1f   print_integral_result
    mov.s  $f0, $f18                # Gán +0.0 dương chuẩn xác

print_integral_result:
    # --------------------------------------------------------------------------
    # 6. In kết quả ra màn hình terminal
    # --------------------------------------------------------------------------
    li    $v0, 2                    # syscall 2: print_float
    mov.s $f12, $f0                 # Nạp kết quả vào $f12
    syscall

    li    $v0, 4
    la    $a0, newline
    syscall

    j     exit_program

# ==============================================================================
# THỦ TỤC CON: eval_antiderivative
# Tính: P(x) = (a/7)*x^7 + (b/6)*x^6 + (c/2)*x^2
# Đầu vào:
#   - $f12 : giá trị x (u hoặc v)
#   - $f3  : hệ số a
#   - $f4  : hệ số b
#   - $f5  : hệ số c
# Đầu ra:
#   - $f0  : giá trị P(x)
# ==============================================================================
eval_antiderivative:
    # Tính các lũy thừa của x
    mul.s $f20, $f12, $f12          # $f20 = x^2
    mul.s $f21, $f20, $f20          # $f21 = x^4
    mul.s $f22, $f21, $f12          # $f22 = x^5
    mul.s $f23, $f22, $f12          # $f23 = x^6
    mul.s $f24, $f23, $f12          # $f24 = x^7

    # Số hạng 1: Term1 = (a / 7.0) * x^7
    l.s   $f25, const_seven         # $f25 = 7.0
    div.s $f26, $f3, $f25           # $f26 = a / 7.0
    mul.s $f27, $f26, $f24          # $f27 = (a / 7.0) * x^7

    # Số hạng 2: Term2 = (b / 6.0) * x^6
    l.s   $f28, const_six           # $f28 = 6.0
    div.s $f29, $f4, $f28           # $f29 = b / 6.0
    mul.s $f30, $f29, $f23          # $f30 = (b / 6.0) * x^6

    # Số hạng 3: Term3 = (c / 2.0) * x^2
    l.s   $f31, const_two           # $f31 = 2.0
    div.s $f18, $f5, $f31           # $f18 = c / 2.0
    mul.s $f19, $f18, $f20          # $f19 = (c / 2.0) * x^2

    # P(x) = Term1 + Term2 + Term3
    add.s $f0, $f27, $f30           # $f0 = Term1 + Term2
    add.s $f0, $f0, $f19            # $f0 = Term1 + Term2 + Term3

    jr    $ra                       # Quay về hàm gọi

# ==============================================================================
# BÁO LỖI NGOẠI LỆ MẪU SỐ BẰNG 0
# ==============================================================================
error_denominator_zero:
    li   $v0, 4
    la   $a0, err_div_zero
    syscall
    j    exit_program

exit_program:
    li   $v0, 10                    # Syscall 10: Thoát an toàn
    syscall
