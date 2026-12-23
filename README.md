# Assignment 2 – Register and Memory Operations Analyzer

## A. Project overview

The program shows how changing one part of a register affects the whole value. It reads five numbers from memory and performs four bitwise operations on one byte. I used the SASM debugger to check how addition and subtraction changed the processor flags.

The initial values are in `.data`. The program saves the results in `.bss` before printing them. This way I can compare what was in a register at a breakpoint with what was saved in memory.

[Source code](src/register_analyzer.asm) · [How to run](#f-how-to-run)

## B. Register organization

### Loading the values

General-purpose registers can hold numbers, addresses and results. For example, the program first uses `RBX` to store 250 and later uses it to hold the address of the array.

| Variable | Declaration | Destination | Value after loading |
|---|---|---|---|
| `value_a` | `dq 100` | RAX | 100 |
| `value_b` | `dq 250` | RBX | 250 |
| `value_c` | `dq 500` | RCX | 500 |
| `byte_data` | `db 0x3A` | AL | 0x3A |
| `word_data` | `dw 0x1234` | DX | 0x1234 |

At line 48, RAX contains 100, or `0x64`. Loading `byte_data` into AL replaces the low byte with `0x3A`, so RAX becomes 58. Loading `word_data` into DX replaces only the low 16 bits of RDX. In this run RDX changed from `0x9C4900` to `0x9C1234`.

### Register sizes

Each row shows different parts of the same register. The low byte contains bits 0–7 and the high byte contains bits 8–15 of the low word.

| 64-bit | 32-bit | 16-bit | High byte | Low byte |
|---|---|---|---|---|
| RAX | EAX | AX | AH | AL |
| RBX | EBX | BX | BH | BL |
| RCX | ECX | CX | CH | CL |
| RDX | EDX | DX | DH | DL |

I loaded RAX once and changed AL, AX and EAX in order. The debugger stops on the line after each change. The values in both tables are hexadecimal.

| Line | Write | RAX |
|---:|---|---|
| 52 | Initial load | `123456789ABCDEF0` |
| 54 | AL = `55` | `123456789ABCDE55` |
| 56 | AX = `1122` | `123456789ABC1122` |
| 58 | EAX = `AABBCCDD` | `00000000AABBCCDD` |

| Line | EAX | AX | AH | AL |
|---:|---|---|---|---|
| 52 | `9ABCDEF0` | `DEF0` | `DE` | `F0` |
| 54 | `9ABCDE55` | `DE55` | `DE` | `55` |
| 56 | `9ABC1122` | `1122` | `11` | `22` |
| 58 | `AABBCCDD` | `CCDD` | `CC` | `DD` |

Writing to AL changes one byte. Writing to AX changes two bytes, including both AH and AL. The other bytes stay the same. In 64-bit mode, x86-64 defines a write to a 32-bit general-purpose register as a zero extension to 64 bits. This means the new value of RAX depends only on the value written to EAX. The upper 32 bits become zero without an extra instruction.

The same rule applies to EBX, ECX and EDX. Before the 32-bit writes, the program copies AH into BL and AL into BH. This gives `BX = 0xDDCC`. Copying BX into CX gives the same value. Copying CH into DL and CL into DH reverses the bytes again, giving `DX = 0xCCDD`.

**Line 52 — Initial value of RAX**

![RAX before any changes](docs/screenshots/rax.jpg)

**Line 54 — After writing 0x55 to AL**

![Only the low byte changed](docs/screenshots/al.jpg)

**Line 56 — After writing 0x1122 to AX**

![AH holds 0x11 and AL holds 0x22](docs/screenshots/ax.jpg)

**Line 58 — After writing 0xAABBCCDD to EAX**

![The upper 32 bits of RAX are zero](docs/screenshots/eax.jpg)

### Special-purpose registers

| Register | Purpose |
|---|---|
| RIP | Holds the address of the next instruction to execute. |
| RFLAGS | Contains status and control bits. SASM shows the lower 32 bits as `eflags`. |
| RSP | Points to the top of the stack. A 64-bit push decreases it by 8 bytes. |
| RBP | Can hold a general value or act as a frame pointer. Here it saves the stack position after `push rbp`. |
| CS | Selects the code segment and is involved in selecting the execution mode. |
| DS | The default data segment for most memory reads and writes. |
| SS | The segment used for stack access. |
| ES | The extra data segment, traditionally used for the destination of string operations. |

In 64-bit mode the processor treats the bases of CS, DS, SS and ES as zero. The program leaves the segment registers unchanged.

At line 52, RIP was `0x401511`. At line 54, it was `0x40151A`. Between those stops the processor executed a 7-byte store and a 2-byte move, so RIP advanced by 9 bytes. Instruction lengths can vary. A jump or call can also send RIP to another address.

RSP stayed at `0x61FE58` during these calculations. RBP was `0x61FE60` because the program pushed RBX after copying RSP to RBP. The program restores RBX and RBP before returning.

## C. Addressing modes

In NASM the destination comes first. A register operand takes its value from a register. An immediate operand is a constant written in the instruction.

| Instruction | Source | Destination |
|---|---|---|
| `mov rax,rbx` | RBX (`0xAABBCCDD`) | RAX |
| `mov rcx,100` | Constant 100 | RCX |
| `mov rdx,0x1234` | Constant `0x1234` | RDX |

### Reading the array

```nasm
numbers dq 10,20,30,40,50
```

Each `dq` element occupies 8 bytes. The effective address is `base + index * scale + displacement`. RBX holds the base address, RCX holds the index, the scale is 8 and the displacement is an extra number of bytes.

`mov rax,[numbers]` reads the first value directly by its label. With `default rel`, NASM encodes this label access relative to RIP. To read the same value indirectly, `lea rbx,[numbers]` puts the address into RBX. The next instruction, `mov rax,[rbx]`, reads the value at that address.

| Mode | Operand | Offset | Value |
|---|---|---:|---:|
| Direct | `[numbers]` | 0 | 10 |
| Indirect | `[rbx]` | 0 | 10 |
| Displacement | `[rbx+8]` | 8 | 20 |
| Index 2 | `[rbx+rcx*8]` | 16 | 30 |
| Index 3 | `[rbx+rcx*8]` | 24 | 40 |
| Index 3 plus 8 bytes | `[rbx+rcx*8+8]` | 32 | 50 |

**Line 88 — Reading the third element**

In this run the array started at `0x40502B`. With RCX equal to 2, the processor added 16 bytes to the base address. The third element at `0x40503B` contained 30, which appears in RAX as `0x1E`.

![RBX holds the array address, RCX holds 2 and RAX holds 30](docs/screenshots/indexed.jpg)

**Line 95 — Comparing the original array and the saved results**

For the fifth element, the offset was `3 * 8 + 8 = 32` bytes. The address was `0x40504B` and the value was 50. The first element appears twice in the saved results because the program stores it in both `direct_value` and `indirect_value`. The remaining values are stored in `second_number` through `fifth_number`.

![Original array and six saved values in memory](docs/screenshots/memory.jpg)

## D. Processor flags

The yellow line in SASM shows the next instruction. To check the flags, I put each breakpoint on the `mov` immediately after the calculation. The arithmetic has already happened at that point. The store keeps the flags unchanged.

| Flag | What it shows |
|---|---|
| ZF, Zero Flag | The result is zero. |
| CF, Carry Flag | An unsigned addition produced a carry or a subtraction needed a borrow. |
| SF, Sign Flag | The highest bit of the result is 1. Its position depends on the operand size. |
| OF, Overflow Flag | The signed result is outside the range of the destination. |

### Results from SASM

The same 16-bit subtraction tests both CF and SF, so three calculations cover all four flags.

| Operation | Result | ZF | CF | SF | OF |
|---|---|---:|---:|---:|---:|
| 25 − 25 | `0` | 1 | 0 | 0 | 0 |
| 3 − 5 | `0xFFFE` | 0 | 1 | 1 | 0 |
| 127 + 1 | `0x80` | 0 | 0 | 1 | 1 |

**Line 97 — 25 − 25 in RAX (64 bits)**

Subtracting a number from itself gives zero, so ZF becomes 1. No borrow is needed and the sign bit is clear. SASM shows `EFLAGS = 0x246`.

![Zero flag set after subtracting 25 from 25](docs/screenshots/zero.jpg)

**Line 101 — 3 − 5 in AX (16 bits)**

Since 3 is smaller than 5, unsigned subtraction needs a borrow and CF becomes 1. The 16-bit result wraps to 65534, or `0xFFFE`. Bit 15 is 1, so SF is set. The same bits represent −2 as a signed number. This fits in 16 bits, so OF stays clear. SASM shows `EFLAGS = 0x293`.

![Carry and sign flags set after subtracting 5 from 3](docs/screenshots/borrow.jpg)

**Line 105 — 127 + 1 in AL (8 bits)**

The largest signed 8-bit number is 127. Adding 1 changes `01111111` to `10000000`, which represents −128 in signed 8-bit arithmetic. OF and SF are set. As an unsigned number, 128 fits in a byte, so CF stays clear. SASM shows `EFLAGS = 0xA92`.

RAX shows `0xFF80` because AH still holds `0xFF` from the previous subtraction. The addition used only AL, so its result is `0x80`.

![Sign and overflow flags set after adding 1 to 127](docs/screenshots/overflow.jpg)

## E. Bitwise operations

The program loads `bit_a` into AL before each operation. The two input bytes are `0x3C` (`00111100`) and `0x0F` (`00001111`). Bit 0 is the rightmost bit.

| Operation | A | B | Result | Binary result |
|---|---|---|---|---|
| AND | `0x3C` | `0x0F` | `0x0C` | `00001100` |
| OR | `0x3C` | `0x0F` | `0x3F` | `00111111` |
| XOR | `0x3C` | `0x0F` | `0x33` | `00110011` |
| NOT | `0x3C` | — | `0xC3` | `11000011` |

AND, OR and XOR clear CF and OF and update ZF and SF from the result. All three results here were nonzero and had bit 7 clear. All four flags under study were therefore zero.

**Line 109 — AND**

AND keeps a bit only when both operands have a 1 in that position. The two bytes share bits 2 and 3.

![AL holds 0x0C after AND](docs/screenshots/and.jpg)

**Line 113 — OR**

OR sets a bit when at least one operand has a 1 there. In this example bits 0 through 5 are set.

![AL holds 0x3F after OR](docs/screenshots/or.jpg)

**Line 117 — XOR**

XOR sets a bit when the two bits differ. Bits 0, 1, 4 and 5 differ. Both inputs have a 1 at positions 2 and 3, so XOR clears those positions.

![AL holds 0x33 after XOR](docs/screenshots/xor.jpg)

**Line 121 — NOT**

NOT flips all eight bits of AL, turning `00111100` into `11000011`. Bits 0, 1, 6 and 7 are set. The x86 instruction changes only its destination and leaves the flags alone. EFLAGS stayed at `0x206` before and after NOT. Even though bit 7 changed from 0 to 1, SF stayed at 0.

![AL holds 0xC3 and EFLAGS is still 0x206 after NOT](docs/screenshots/not.jpg)

## F. How to run

1. Open SASM. In the build settings select NASM and x64 mode. The program uses the `io64.inc` file supplied with SASM.
2. Open [src/register_analyzer.asm](src/register_analyzer.asm) with **Ctrl+O**.
3. Press **Ctrl+F9** to build and **F9** to run. The data is already in the program, so no keyboard input is needed.
4. For debugging, click beside a line number or press **F8** on that line to set a breakpoint. Press **F5** to start debugging and press it again to continue to the next breakpoint. **F10** steps over one instruction.
5. Use **Ctrl+R** to show the registers and **Ctrl+M** to show memory. At line 120, press **F10** once to compare AL and EFLAGS on either side of `not al`.

### Checking the results again

The following commands work in the GDB field at the bottom of SASM while the program is paused. Leave the **Print** (`Вывести`) box unchecked when entering a complete GDB command.

| Lines | GDB command |
|---|---|
| 52, 54, 56, 58 | `info registers rax eax ax ah al rip` |
| 69 | `info registers bx bh bl cx dx rip` |
| 77 | `info registers rax rbx rcx rdx rip rsp` |
| 82, 88 | `x/5dg &numbers` |
| 95 | `x/6dg &direct_value` |
| 97, 101, 105 | `info registers rax ax al rip rsp eflags` |
| 109, 113, 117 | `info registers al eflags` |
| 120, 121 | `info registers al eflags` |
| 123 | `x/4xb &and_result` |

The addresses can change between builds. The register values and the offsets within the array are what matter. The program prints the array values in decimal and the bitwise results in hexadecimal. For example, `c` in the output means `0x0C`.

![Successful SASM build and program output](docs/screenshots/output.jpg)

## G. Reflection

The part I found most useful was seeing different values for RAX, AX and AL at the same breakpoint. After adding 1 to 127, I had to check which part of RAX the instruction actually used. Looking at AL explained the result, and checking OF and CF showed why 128 fits in an unsigned byte but causes signed overflow.

The array example helped me understand what happens when I write `numbers[2]` in C++. In assembly I can see the starting address and the 16 bytes needed to reach the third element. I also saw how a mask such as `0x0F` can keep just the lower four bits. The same idea can be used to check individual settings stored in a byte, while OR can enable a setting and XOR can toggle it.
