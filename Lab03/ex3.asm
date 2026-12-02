# ==============================================================================
# TRƯỜNG ĐẠI HỌC BÁCH KHOA - ĐHQG TP.HCM
# KHOA KHOA HỌC & KỸ THUẬT MÁY TÍNH
# ------------------------------------------------------------------------------
# BÁO CÁO BÀI TẬP THỰC HÀNH KIẾN TRÚC MÁY TÍNH (CO2008) - HK261
# LAB 3: ADVANCED INSTRUCTIONS (FLOATING-POINT & FILE I/O)
# BÀI 3 (EXERCISE 3): CẤP PHÁT BỘ NHỚ ĐỘNG (HEAP) & THAO TÁC ĐỌC/GHI TẬP TIN
# ==============================================================================
# Thông tin sinh viên:
#   - Họ và tên:   Đào Duy Tùng
#   - MSSV:        2033364
#   - Lớp:         L01
# ==============================================================================
#
# YÊU CẦU ĐỀ BÀI (EXERCISE 3):
# 1. Tạo thủ công file văn bản raw_input.txt với định dạng:
#       <name>,<id>,<address>,<age>,<religion>
#    Ví dụ: Davy Jones,2251234,168 Ly Thuong Kiet St District 10 Ward 14 HCMC,69,None
# 2. Mở file raw_input.txt để đọc dòng văn bản đó.
# 3. Khai báo chuỗi trong bộ nhớ Heap thông qua cấp phát động (Dynamic Memory Allocation - syscall 9).
#    Kích thước vùng nhớ Heap phải đủ lớn để chứa chuỗi đọc từ file.
# 4. Sao chép chuỗi từ buffer đọc file sang chuỗi trong bộ nhớ Heap.
# 5. Phân tách và in kết quả ra màn hình terminal theo đúng định dạng:
#       -----Student personal information-----
#       Name: <name>
#       ID: <id>
#       Address: <address>
#       Age: <age>
#       Religion: <religion>
# 6. Ghi toàn bộ kết quả đã định dạng ở trên vào tập tin formatted_result.txt.
#
# Ý TƯỞNG XỬ LÝ (SOLUTION IDEA):
# - Bước 1 (Đọc file): Mở raw_input.txt (syscall 13, flag 0), đọc vào read_buffer
#   (syscall 14), đóng file (syscall 16); bắt lỗi không mở được hoặc file rỗng.
# - Bước 2 (Cấp phát động Heap): Gọi syscall 9 (sbrk) cấp phát đúng (bytes_read + 1)
#   byte trên Heap và sao chép toàn bộ chuỗi từ read_buffer sang Heap.
# - Bước 3 (Parse CSV 5 trường): Duyệt chuỗi trên Heap, dừng tại '\r'/'\n', thay ','
#   bằng '\0' và lưu 5 con trỏ vào field_ptrs[0..4]; bắt lỗi nếu khác 5 trường, đồng
#   thời cắt khoảng trắng thừa ở 2 đầu của cả 5 trường.
# - Bước 4 (Xuất & ghi file): Nối nhãn + dữ liệu vào output_buffer (có chống tràn),
#   in ra terminal (syscall 4) và ghi ra formatted_result.txt (syscall 13/15/16).
#
# ==============================================================================
# I. PHÂN TÍCH NGOẠI LỆ TOÀN DIỆN & CÁC TRƯỜNG HỢP BIÊN (EDGE CASES):
# ==============================================================================
# 1. Ngoại lệ tập tin đầu vào không tồn tại hoặc không mở được:
#    - Khi gọi syscall 13 để mở raw_input.txt, nếu file không tồn tại hoặc lỗi quyền truy cập,
#      hệ điều hành trả về file descriptor âm ($v0 < 0).
#    - Giải pháp an toàn: Kiểm tra `bltz $v0, error_open_input`. Chương trình in thông báo lỗi
#      rõ ràng và dừng an toàn, không để chương trình cố đọc file descriptor rác gây crash.
#
# 2. Ngoại lệ tập tin rỗng (Empty File) hoặc lỗi đọc file:
#    - Khi gọi syscall 14 để đọc file, nếu số byte đọc được <= 0, file rỗng hoặc bị lỗi I/O.
#    - Giải pháp an toàn: Đóng file ngay lập tức (`syscall 16`) và báo lỗi:
#      "Error: Input file raw_input.txt is empty or read error!\n".
#
# 3. Ngoại lệ định dạng chuỗi sai (Malformed CSV format):
#    - Cần đủ đúng 4 dấu phẩy ',' để tách thành 5 trường dữ liệu.
#    - Nếu số lượng dấu phẩy < 4, file không đủ trường thông tin.
#    - Giải pháp an toàn: Bộ tách từ đếm số lượng dấu phẩy, nếu không đủ 4 dấu phẩy sẽ báo lỗi:
#      "Error: Invalid input format! Expected 5 comma-separated fields.\n".
#
# 4. Xử lý ký tự xuống dòng ở cuối file (\r, \n):
#    - File text soạn trên Windows (CRLF) hoặc Unix/Mac (LF) thường có ký tự '\r' hoặc '\n'
#      ở cuối dòng. Nếu không loại bỏ, trường religion sẽ bị đẩy xuống dòng lỗi.
#    - Giải pháp: Thuật toán quét và thay thế các ký tự '\r', '\n' ở cuối chuỗi bằng '\0'.
#
# 5. Đảm bảo an toàn tài nguyên (Resource Leak Prevention):
#    - Mọi file descriptor đều được đóng qua `syscall 16` ngay sau khi hoàn thành thao tác.
#    - Bộ nhớ động Heap được cấp phát chính xác số byte thực tế đọc được + 1 (cho null-terminator).
#
# ==============================================================================
# II. ÁNH XẠ THANH GHI SỬ DỤNG:
# ==============================================================================
#   - $s0 : File descriptor của raw_input.txt / formatted_result.txt
#   - $s1 : Số byte thực tế đọc được từ file raw_input.txt
#   - $s2 : Con trỏ vùng nhớ Heap được cấp phát động (chuỗi gốc trong heap)
#   - $s3 : Con trỏ bộ đệm đầu ra formatted_buffer
#   - $s4 : Tổng độ dài chuỗi kết quả đã ghi vào formatted_buffer
#   - $s5, $s6, $s7: Con trỏ tới các trường sau khi phân tách
# ==============================================================================

.data
    # Tên tập tin
    fin_name:       .asciiz "raw_input.txt"
    fout_name:      .asciiz "formatted_result.txt"

    # Nhãn hiển thị thông tin
    str_header:     .asciiz "-----Student personal information-----\n"
    lbl_name:       .asciiz "Name: "
    lbl_id:         .asciiz "ID: "
    lbl_addr:       .asciiz "Address: "
    lbl_age:        .asciiz "Age: "
    lbl_religion:   .asciiz "Religion: "
    newline:        .asciiz "\n"

    # Thông báo lỗi ngoại lệ
    err_fin_open:   .asciiz "Error: Could not open input file raw_input.txt!\n"
    err_fin_empty:  .asciiz "Error: Input file raw_input.txt is empty or read error!\n"
    err_format:     .asciiz "Error: Invalid input format! Expected 5 comma-separated fields.\n"
    err_fout_open:  .asciiz "Error: Could not open/create output file formatted_result.txt!\n"
    msg_success:    .asciiz "\n[SUCCESS] Result successfully formatted and saved to formatted_result.txt\n"

    # Vùng đệm tạm thời để đọc file và chứa chuỗi kết quả
    read_buffer:    .space 1024
    output_buffer:  .space 2048

    # Mảng 5 con trỏ lưu địa chỉ 5 trường dữ liệu: name, id, address, age, religion
    field_ptrs:     .word 0, 0, 0, 0, 0

.text
.globl main

main:
    # --------------------------------------------------------------------------
    # BƯỚC 1: Mở file raw_input.txt để đọc (Syscall 13, cờ = 0)
    # --------------------------------------------------------------------------
    li   $v0, 13                    # syscall 13: open file
    la   $a0, fin_name              # Tên file cần mở
    li   $a1, 0                     # Cờ mở: 0 = read-only
    li   $a2, 0                     # Mode (bỏ qua)
    syscall
    move $s0, $v0                   # Lưu file descriptor vào $s0

    # Kiểm tra ngoại lệ mở file
    bltz $s0, error_open_input

    # --------------------------------------------------------------------------
    # BƯỚC 2: Đọc dữ liệu từ file vào read_buffer (Syscall 14)
    # --------------------------------------------------------------------------
    li   $v0, 14                    # syscall 14: read from file
    move $a0, $s0                   # file descriptor
    la   $a1, read_buffer           # Địa chỉ buffer nhận dữ liệu
    li   $a2, 1023                  # Đọc tối đa 1023 byte (dành 1 byte cho null-terminator)
    syscall
    move $s1, $v0                   # $s1 = số byte thực tế đọc được

    # Đóng file raw_input.txt ngay sau khi đọc xong
    li   $v0, 16                    # syscall 16: close file
    move $a0, $s0
    syscall

    # Kiểm tra ngoại lệ file rỗng hoặc lỗi đọc
    blez $s1, error_empty_input

    # Đặt ký tự kết thúc chuỗi '\0' vào cuối read_buffer
    la   $t0, read_buffer
    add  $t1, $t0, $s1              # $t1 = read_buffer + bytes_read
    sb   $zero, 0($t1)              # null-terminate buffer

    # --------------------------------------------------------------------------
    # BƯỚC 3: Cấp phát bộ nhớ động (Heap Memory) bằng Syscall 9 (sbrk)
    # --------------------------------------------------------------------------
    addi $a0, $s1, 1                # Cấp phát đúng (bytes_read + 1) byte
    li   $v0, 9                     # syscall 9: allocate heap memory (sbrk)
    syscall
    move $s2, $v0                   # $s2 = địa chỉ chuỗi được cấp phát trên Heap

    # --------------------------------------------------------------------------
    # BƯỚC 4: Sao chép dữ liệu từ read_buffer sang vùng nhớ Heap
    # --------------------------------------------------------------------------
    la   $t0, read_buffer           # Con trỏ nguồn
    move $t1, $s2                   # Con trỏ đích trên Heap
copy_to_heap_loop:
    lb   $t2, 0($t0)
    sb   $t2, 0($t1)
    beqz $t2, copy_done             # Gặp '\0' thì dừng sao chép
    addi $t0, $t0, 1
    addi $t1, $t1, 1
    j    copy_to_heap_loop

copy_done:
    # --------------------------------------------------------------------------
    # BƯỚC 5: Phân tích cú pháp chuỗi trên Heap (Tokenize 5 trường qua dấu phẩy)
    # Định dạng: <name>,<id>,<address>,<age>,<religion>
    # --------------------------------------------------------------------------
    # Bỏ qua khoảng trắng đầu dòng (leading spaces / tabs) cho trường 1 (name)
    move $t0, $s2                   # Con trỏ duyệt trên Heap
skip_first_ws:
    lb   $t9, 0($t0)
    li   $t4, 32                    # ' '
    beq  $t9, $t4, adv_first_ws
    li   $t4, 9                     # '\t'
    beq  $t9, $t4, adv_first_ws
    j    init_first_field
adv_first_ws:
    addi $t0, $t0, 1
    j    skip_first_ws

init_first_field:
    la   $t8, field_ptrs            # Địa chỉ mảng con trỏ lưu 5 trường
    sw   $t0, 0($t8)                # Trường 1 (name) bắt đầu tại ký tự hợp lệ đầu tiên
    li   $t3, 1                     # Đếm số trường đã tìm thấy ($t3 = 1)

parse_loop:
    lb   $t1, 0($t0)
    beqz $t1, check_parse_complete  # Gặp '\0' kết thúc chuỗi

    # Kiểm tra nếu gặp ký tự xuống dòng '\r' hoặc '\n' thì kết thúc dòng đầu tiên ngay
    li   $t4, 13                    # '\r' (CR)
    beq  $t1, $t4, stop_at_newline
    li   $t4, 10                    # '\n' (LF)
    beq  $t1, $t4, stop_at_newline

    # Kiểm tra dấu phẩy ',' (ASCII 44)
    li   $t4, 44                    # ','
    bne  $t1, $t4, parse_next_char

    # Nếu đã có đủ 5 trường mà vẫn còn dấu phẩy -> Dư trường (> 5 fields) => Báo lỗi!
    li   $t6, 5
    bge  $t3, $t6, error_invalid_format

    # Nếu gặp dấu phẩy hợp lệ:
    sb   $zero, 0($t0)              # Thay dấu ',' bằng '\0' để ngắt chuỗi trường hiện tại
    addi $t5, $t0, 1                # Địa chỉ bắt đầu của trường kế tiếp

    # Bỏ qua khoảng trắng đầu trường (leading spaces / tabs) nếu có
skip_leading_ws:
    lb   $t9, 0($t5)
    li   $t4, 32                    # ' '
    beq  $t9, $t4, advance_ws
    li   $t4, 9                     # '\t'
    beq  $t9, $t4, advance_ws
    j    store_field_ptr

advance_ws:
    addi $t5, $t5, 1
    j    skip_leading_ws

store_field_ptr:
    # Lưu địa chỉ trường tiếp theo vào mảng field_ptrs
    sll  $t7, $t3, 2                # $t7 = index * 4
    add  $t7, $t8, $t7              # Địa chỉ phần tử trong field_ptrs
    sw   $t5, 0($t7)                # Lưu địa chỉ vào field_ptrs[index]
    addi $t3, $t3, 1                # Tăng số trường lên 1
    j    parse_next_char

stop_at_newline:
    sb   $zero, 0($t0)              # Cắt bỏ '\r' hoặc '\n' và dừng đọc dòng 1
    j    check_parse_complete

parse_next_char:
    addi $t0, $t0, 1
    j    parse_loop

check_parse_complete:
    # 1. Kiểm tra ngoại lệ TRƯỚC TIÊN: phải tìm đủ đúng 5 trường ($t3 == 5)
    li   $t6, 5
    bne  $t3, $t6, error_invalid_format

    # 2. Cắt tỉa khoảng trắng thừa ở cuối (trailing spaces/tabs) cho TẤT CẢ 5 trường
    la   $t8, field_ptrs
    li   $t6, 0                     # Chỉ số trường i = 0..4
trim_all_fields_loop:
    li   $t7, 5
    bge  $t6, $t7, parse_all_done
    sll  $t9, $t6, 2                # i * 4
    add  $t9, $t8, $t9
    lw   $t2, 0($t9)                # $t2 = địa chỉ bắt đầu field[i]
    move $t0, $t2                   # $t0 duyệt tới cuối field[i]
trim_end_loop:
    lb   $t1, 0($t0)
    beqz $t1, trim_backward
    addi $t0, $t0, 1
    j    trim_end_loop

trim_backward:
    ble  $t0, $t2, trim_next_field
    addi $t0, $t0, -1
    lb   $t1, 0($t0)
    li   $t4, 32                    # ' '
    beq  $t1, $t4, do_trim
    li   $t4, 9                     # '\t'
    beq  $t1, $t4, do_trim
    li   $t4, 13                    # '\r'
    beq  $t1, $t4, do_trim
    li   $t4, 10                    # '\n'
    beq  $t1, $t4, do_trim
    j    trim_next_field

do_trim:
    sb   $zero, 0($t0)
    j    trim_backward

trim_next_field:
    addi $t6, $t6, 1
    j    trim_all_fields_loop

parse_all_done:

    # --------------------------------------------------------------------------
    # BƯỚC 6: Xây dựng chuỗi kết quả định dạng hoàn chỉnh trong output_buffer
    # --------------------------------------------------------------------------
    la   $s3, output_buffer         # Con trỏ ghi output_buffer
    li   $s4, 0                     # Tổng số byte ghi vào output_buffer

    # 1. Ghi Header: "-----Student personal information-----\n"
    la   $a0, str_header
    jal  append_string

    # 2. Ghi Name: "Name: " + <name> + "\n"
    la   $a0, lbl_name
    jal  append_string
    la   $t8, field_ptrs
    lw   $a0, 0($t8)                # field_ptrs[0] = name
    jal  append_string
    la   $a0, newline
    jal  append_string

    # 3. Ghi ID: "ID: " + <id> + "\n"
    la   $a0, lbl_id
    jal  append_string
    la   $t8, field_ptrs
    lw   $a0, 4($t8)                # field_ptrs[1] = id
    jal  append_string
    la   $a0, newline
    jal  append_string

    # 4. Ghi Address: "Address: " + <address> + "\n"
    la   $a0, lbl_addr
    jal  append_string
    la   $t8, field_ptrs
    lw   $a0, 8($t8)                # field_ptrs[2] = address
    jal  append_string
    la   $a0, newline
    jal  append_string

    # 5. Ghi Age: "Age: " + <age> + "\n"
    la   $a0, lbl_age
    jal  append_string
    la   $t8, field_ptrs
    lw   $a0, 12($t8)               # field_ptrs[3] = age
    jal  append_string
    la   $a0, newline
    jal  append_string

    # 6. Ghi Religion: "Religion: " + <religion> + "\n"
    la   $a0, lbl_religion
    jal  append_string
    la   $t8, field_ptrs
    lw   $a0, 16($t8)               # field_ptrs[4] = religion
    jal  append_string
    la   $a0, newline
    jal  append_string

    # Đảm bảo output_buffer kết thúc bằng '\0'
    sb   $zero, 0($s3)

    # --------------------------------------------------------------------------
    # BƯỚC 7: In chuỗi kết quả định dạng ra màn hình terminal (Syscall 4)
    # --------------------------------------------------------------------------
    li   $v0, 4
    la   $a0, output_buffer
    syscall

    # --------------------------------------------------------------------------
    # BƯỚC 8: Mở file formatted_result.txt để ghi (Syscall 13, cờ = 1)
    # --------------------------------------------------------------------------
    li   $v0, 13                    # syscall 13: open file
    la   $a0, fout_name             # Tên file xuất
    li   $a1, 1                     # Cờ mở: 1 = write-only (tạo mới hoặc ghi đè)
    li   $a2, 0                     # Mode (bỏ qua)
    syscall
    move $s0, $v0                   # Lưu file descriptor vào $s0

    # Kiểm tra ngoại lệ mở file ghi
    bltz $s0, error_open_output

    # --------------------------------------------------------------------------
    # BƯỚC 9: Ghi toàn bộ nội dung output_buffer vào formatted_result.txt (Syscall 15)
    # --------------------------------------------------------------------------
    li   $v0, 15                    # syscall 15: write to file
    move $a0, $s0                   # file descriptor
    la   $a1, output_buffer         # buffer dữ liệu
    move $a2, $s4                   # số lượng byte cần ghi
    syscall

    # --------------------------------------------------------------------------
    # BƯỚC 10: Đóng file xuất (Syscall 16)
    # --------------------------------------------------------------------------
    li   $v0, 16                    # syscall 16: close file
    move $a0, $s0
    syscall

    # Thông báo hoàn tất thành công
    li   $v0, 4
    la   $a0, msg_success
    syscall

    j    exit_program

# ==============================================================================
# HÀM TRỢ GIÚP: append_string
# Nối chuỗi nguồn tại địa chỉ $a0 vào con trỏ $s3, cập nhật $s3 và độ dài $s4
# Có kiểm tra biên an toàn (Buffer Overflow Protection - giới hạn 2040 bytes)
# ==============================================================================
append_string:
    move $t0, $a0
append_loop:
    lb   $t1, 0($t0)
    beqz $t1, append_done
    # Chống tràn bộ đệm output_buffer (kích thước 2048)
    li   $t2, 2040
    bge  $s4, $t2, append_done
    sb   $t1, 0($s3)
    addi $s3, $s3, 1
    addi $s4, $s4, 1
    addi $t0, $t0, 1
    j    append_loop
append_done:
    jr   $ra

# ==============================================================================
# CÁC ROUTINE XỬ LÝ NGOẠI LỆ AN TOÀN
# ==============================================================================
error_open_input:
    li   $v0, 4
    la   $a0, err_fin_open
    syscall
    j    exit_program

error_empty_input:
    li   $v0, 4
    la   $a0, err_fin_empty
    syscall
    j    exit_program

error_invalid_format:
    li   $v0, 4
    la   $a0, err_format
    syscall
    j    exit_program

error_open_output:
    li   $v0, 4
    la   $a0, err_fout_open
    syscall
    j    exit_program

exit_program:
    li   $v0, 10                    # Thoát chương trình sạch sẽ
    syscall
