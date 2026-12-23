%include "io64.inc"
default rel

section .data
    value_a dq 100
    value_b dq 250
    value_c dq 500
    byte_data db 0x3A
    word_data dw 0x1234

    numbers dq 10,20,30,40,50

    bit_a db 0x3C
    bit_b db 0x0F

section .bss
    stored_rax resq 1
    after_al resq 1
    after_ax resq 1
    after_eax resq 1

    direct_value resq 1
    indirect_value resq 1
    second_number resq 1
    third_number resq 1
    fourth_number resq 1
    fifth_number resq 1

    zero_result resq 1
    borrow_result resw 1
    overflow_result resb 1

    and_result resb 1
    or_result resb 1
    xor_result resb 1
    not_result resb 1

section .text
    global main
main:
    push rbp
    mov rbp,rsp
    push rbx

    mov rax,[value_a]
    mov rbx,[value_b]
    mov rcx,[value_c]
    mov al,[byte_data]
    mov dx,[word_data]

    mov rax,0x123456789ABCDEF0
    mov [stored_rax],rax
    mov al,0x55
    mov [after_al],rax
    mov ax,0x1122
    mov [after_ax],rax
    mov eax,0xAABBCCDD
    mov [after_eax],rax

    mov rbx,[stored_rax]
    mov rcx,rbx
    mov rdx,rbx
    mov bl,ah
    mov bh,al
    mov cx,bx
    mov dl,ch
    mov dh,cl

    mov ebx,eax
    mov ecx,ebx
    mov edx,ecx

    mov rax,rbx
    mov rcx,100
    mov rdx,0x1234

    mov rax,[numbers]
    mov [direct_value],rax

    lea rbx,[numbers]
    mov rax,[rbx]
    mov [indirect_value],rax

    mov rax,[rbx+8]
    mov [second_number],rax
    mov rcx,2
    mov rax,[rbx+rcx*8]
    mov [third_number],rax
    mov rcx,3
    mov rax,[rbx+rcx*8]
    mov [fourth_number],rax
    mov rax,[rbx+rcx*8+8]
    mov [fifth_number],rax

    mov rax,25
    sub rax,25
    mov [zero_result],rax

    mov ax,3
    sub ax,5
    mov [borrow_result],ax

    mov al,127
    add al,1
    mov [overflow_result],al

    mov al,[bit_a]
    and al,[bit_b]
    mov [and_result],al

    mov al,[bit_a]
    or al,[bit_b]
    mov [or_result],al

    mov al,[bit_a]
    xor al,[bit_b]
    mov [xor_result],al

    mov al,[bit_a]
    not al
    mov [not_result],al

    PRINT_STRING "RAX: "
    PRINT_HEX 8,[stored_rax]
    NEWLINE
    PRINT_STRING "After AL: "
    PRINT_HEX 8,[after_al]
    NEWLINE
    PRINT_STRING "After AX: "
    PRINT_HEX 8,[after_ax]
    NEWLINE
    PRINT_STRING "After EAX: "
    PRINT_HEX 8,[after_eax]
    NEWLINE

    PRINT_STRING "Direct: "
    PRINT_DEC 8,[direct_value]
    NEWLINE
    PRINT_STRING "Indirect: "
    PRINT_DEC 8,[indirect_value]
    NEWLINE
    PRINT_STRING "Numbers 2 to 5: "
    PRINT_DEC 8,[second_number]
    PRINT_CHAR ' '
    PRINT_DEC 8,[third_number]
    PRINT_CHAR ' '
    PRINT_DEC 8,[fourth_number]
    PRINT_CHAR ' '
    PRINT_DEC 8,[fifth_number]
    NEWLINE

    PRINT_STRING "25 - 25: "
    PRINT_DEC 8,[zero_result]
    NEWLINE
    PRINT_STRING "3 - 5: "
    PRINT_HEX 2,[borrow_result]
    NEWLINE
    PRINT_STRING "127 + 1: "
    PRINT_HEX 1,[overflow_result]
    NEWLINE

    PRINT_STRING "AND: "
    PRINT_HEX 1,[and_result]
    NEWLINE
    PRINT_STRING "OR: "
    PRINT_HEX 1,[or_result]
    NEWLINE
    PRINT_STRING "XOR: "
    PRINT_HEX 1,[xor_result]
    NEWLINE
    PRINT_STRING "NOT: "
    PRINT_HEX 1,[not_result]
    NEWLINE

    pop rbx
    pop rbp
    xor rax,rax
    ret
