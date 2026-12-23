VIETNAM NATIONAL UNIVERSITY, HANOI  
INTERNATIONAL SCHOOL  

**TECHNICAL REPORT**

# Mini Calculator using ARM Assembly on Raspberry Pi 3 Model B

- Group: 9
- Team Leader: Vu Thai Duong
- Class: INS316802 - Computer Architecture and Assembly Language
- Lecturer: TS Nguyen Dang Khoa
- Hanoi, December, 2026

---

## TEAM MEMBER

| Name | ID | Class | Contribution |
|---|---|---|---|
| Vũ Thái Dương | 23070374 | AIT2023B | 33% |
| Đỗ Huy Hiếu | 23070325 | AIT2023A | 34% |
| Hà Mạnh Đức | 23070287 | AIT2023B | 33% |

---

## Table of Contents

- I. Introduction
  - 1.1 Background
  - 1.2 Problem Statement
  - 1.3 Objectives
  - 1.4 Scope
- II. System Design
  - 2.1 Overall Architecture
  - 2.2 Hardware Design and Theoretical Foundations
  - 2.3 Circuit Connection and Two-Phase Polarity Reversal
  - 2.4 QEMU Emulation Setup
- III. Software Design
  - 3.1 Software Architecture
  - 3.2 Memory and State Layout
  - 3.3 Fixed-Point Decimal Representation and Arithmetic Algorithms
  - 3.4 Framebuffer Graphics and User Interface
- IV. Implementation
  - 4.1 Bare-Metal Build and SD Card Setup
  - 4.2 Hardware Assembly
  - 4.3 HDMI Display Result
  - 4.4 Input Scanning and Debounce Implementation
  - 4.5 Fixed-Point Arithmetic and Error-Handling Implementation
- V. Experimental Results
- VI. Discussion
- VII. Future Work
- VIII. Conclusion
- References
- Appendix A. Pin Mapping
- Appendix B. StateBase Memory Map and 19-Key Navigation Tables
- Appendix C. Main Program Structure

---

## Table of Figures

- Figure 1. Overall architecture of the bare-metal ARM mini calculator system.
- Figure 2. Raspberry Pi 3 Model B V1.2 board and 40-pin GPIO header layout.
- Figure 3. KY-023 dual-axis analog joystick module.
- Figure 4. Five-wire GPIO connection diagram between Raspberry Pi 3 Model B and KY-023.
- Figure 5. QEMU raspi2b verification showing the 640x480 framebuffer interface and 19-key decimal keypad layout.
- Figure 6. Software architecture and module dependency of the bare-metal program.
- Figure 7. Assembled hardware prototype connecting Raspberry Pi 3 Model B, KY-023 joystick (5 wires), and HDMI cable.
- Figure 8. Live classroom demonstration on the HDMI monitor displaying 56 - 23 = 33 while controlled by the KY-023 joystick.
- Figure 9. Framebuffer output of fixed-point decimal addition displaying 1.5 + 2.25 = 3.75 on the 19-key keypad.
- Figure 10. Framebuffer output of fixed-point decimal division displaying 11 / 8 = 1.375 with trailing-zero trimming.

## Table of Tables

- Table 1. Five-wire GPIO circuit connection table.
- Table 2. Basic ARMv7 instruction set alignment with course laboratory samples.
- Table 3. StateBase memory layout in RAM.
- Table 4. Nineteen-key 4x5 keypad mapping and four-direction navigation tables.
- Table 5. Experimental test results for live hardware and QEMU fixed-point decimal verification.
- Table 6. Pin mapping summary (Appendix A).

---

## I. Introduction

### 1.1 Background

Writing software directly in ARM assembly without an operating system shows how a processor interacts with memory, peripheral registers, display hardware, and physical I/O pins. In a conventional Linux or desktop environment, the operating system kernel and C standard library hide stack initialization, peripheral memory mapping, video output, timer delays, floating-point arithmetic, and ASCII string conversion behind high-level APIs. In a bare-metal embedded environment, none of those abstractions exist. When a Raspberry Pi boots a bare-metal 32-bit image (`kernel7.img`), the GPU bootloader loads the flat binary into physical RAM at address `0x8000` and hands control directly to the ARM processor cores. Every pixel written to the HDMI screen, every microsecond delay, every GPIO read, and every decimal calculation must be built directly on processor instructions and memory-mapped registers.

The Raspberry Pi 3 Model B V1.2, powered by the Broadcom BCM2837 System-on-Chip (SoC), is widely used in Computer Architecture and Assembly Language courses. When configured with `arm_64bit=0`, its quad-core Cortex-A53 executes the 32-bit ARMv7 instruction set, exposes a 40-pin 3.3 V General Purpose Input/Output (GPIO) header, and communicates with the VideoCore IV GPU through the Mailbox Property Interface [1], [2], [4]. The course laboratory exercises (`COS10004` / `INS316802`) already introduce the Flat Assembler for ARM (`FASMARM`), 8-bit framebuffer initialization (`FBinit8.asm`), an 8x8 bitmap font (`Font8x8.asm`), and the BCM2835 System Timer (`timer2_2Param.asm`) [7], [8]. Extending these same course foundations into a complete interactive decimal calculator connects theoretical topics, such as RISC load-store execution, condition flags, two's complement representation, fixed-point scaling, and memory-mapped I/O, to a working physical device.

### 1.2 Problem Statement

The course project requires designing and building a mini calculator in ARM assembly on Raspberry Pi hardware that supports addition, subtraction, multiplication, division, and standard calculator controls, accepts physical user input, and renders output on an external monitor.

Implementing a complete calculator on bare-metal Raspberry Pi hardware introduces four practical constraints. First, without an operating system, there is no USB HID stack or keyboard driver, so user input must come directly through the GPIO header. Second, the Raspberry Pi 3 Model B does not contain an internal analog-to-digital converter (ADC), whereas standard thumbstick modules such as the KY-023 output continuous analog voltages on their `VRx` and `VRy` pins. Third, restricting the program to basic ARMv7 integer instructions taught in class excludes C runtime libraries, hardware integer division (`sdiv`/`udiv`), 64-bit long multiplication (`smull`), and Vector Floating-Point (VFP) instructions. Supporting real decimal numbers across all four arithmetic operations therefore requires designing a fixed-point arithmetic engine and software division routine in pure integer assembly. Fourth, drawing an interactive 640x480 HDMI interface directly to RAM can easily cause visible screen flicker or double key triggers unless redrawing is localized and input polling is properly debounced.

### 1.3 Objectives

This project has five main objectives:

1. Apply Computer Architecture and ARMv7 assembly theory, including load-store register discipline, CPSR flag testing, memory-mapped I/O, and fixed-point representation, to build a compact bare-metal program (`kernel7.img`) using FASMARM and unmodified course lab drivers (`FBinit8.asm`, `Font8x8.asm`, `timer2_2Param.asm`).
2. Design a smartphone-style 4x5 on-screen keypad with 19 keys (digits `0`-`9`, decimal point `.`, operators `/`, `*`, `-`, `+`, `=`, and controls `C`, `<`, `N`) and a 2-line LCD display on a 640x480 8-bit HDMI framebuffer without screen flicker.
3. Achieve full 4-direction cursor navigation (left, right, up, down) and key selection using a single KY-023 analog joystick wired directly to five GPIO pins, without an external ADC chip, breadboard, or extra push-buttons.
4. Implement signed 32-bit fixed-point decimal arithmetic (`SCALE = 10,000`, up to four decimal places) supporting `+`, `-`, `*`, and `/` on both integers and decimal inputs (such as `1.5 + 2.25 = 3.75`, `1.5 * 2.5 = 3.75`, `11 / 8 = 1.375`, and `1.5 / 0.5 = 3`), chained decimal calculations, sign toggling, decimal-aware backspace, and safe handling for division by zero and overflow.
5. Verify correctness through both QEMU `raspi2b` bare-metal emulation and live physical execution on a Raspberry Pi 3 Model B connected to a classroom HDMI television.

### 1.4 Scope

The target hardware platform is the Raspberry Pi 3 Model B V1.2 using peripheral base address `0x3F000000` (compatible with Raspberry Pi 2B v1.2, 3B, and 3B+). All numeric operands and results use a 32-bit signed fixed-point representation scaled by 10,000, giving an exact symmetric operating range from `-214,748.3647` to `+214,748.3647` with four digits of decimal precision. Trailing zeros after the decimal point are trimmed automatically on finished results while preserved during live typing. Chained operations retain the full fixed-point value, including fractional digits, from the preceding calculation. Parenthesized multi-operator precedence, scientific notation, IEEE-754 floating-point hardware instructions, and USB keyboard input are outside the scope of this project.

---

## II. System Design

### 2.1 Overall Architecture

The system follows a four-layer bare-metal architecture (**Figure 1**) consisting of the physical input layer, the ARMv7 processing layer, the VideoCore GPU Mailbox layer, and the HDMI display layer. On power-up, the VideoCore IV GPU boots first from internal ROM, reads `bootcode.bin`, `start.elf`, and `config.txt` from the FAT32 microSD card, loads `kernel7.img` into RAM at physical address `0x8000`, and releases the ARM CPU cores from reset [1], [8].

Core 0 parks Cores 1 through 3 in an idle loop, initializes its stack pointer at `0x1000`, sends a property request over Mailbox Channel 8 to allocate a 640x480 8-bit framebuffer and load a 4-color palette, configures five GPIO pins for the KY-023 joystick, clears the screen, and enters the main polling loop. Whenever the user tilts the joystick in any of the four directions, the program moves the white selection frame to the adjacent key and repaints only the old and newly selected key tiles. When the user presses the center switch (`SW`), the ASCII key code is passed to the calculator finite state machine, which updates the fixed-point operands or runs the requested arithmetic routine and redraws the 2-line LCD bar at the top of the screen.

*[Insert Figure 1: Block diagram showing KY-023 Joystick -> Raspberry Pi 3B GPIO/ARMv7 Core 0 -> VideoCore Mailbox Framebuffer -> HDMI Monitor]*  
**Figure 1.** Overall architecture of the bare-metal ARM mini calculator system.

### 2.2 Hardware Design and Theoretical Foundations

Understanding how bare-metal ARM assembly drives physical hardware requires grounding the design in four core Computer Architecture concepts covered in the course: the ARMv7 RISC execution model, memory-mapped peripheral I/O, VideoCore Mailbox communication, and the physical characteristics of the Raspberry Pi 3B and KY-023 module.

**ARMv7-A RISC Architecture and Register Model.** The BCM2837 SoC on the Raspberry Pi 3 Model B integrates four ARM Cortex-A53 cores [1]. With `arm_64bit=0` in `config.txt`, the CPU executes the 32-bit ARMv7-A instruction set. ARMv7 is a Reduced Instruction Set Computer (RISC) load-store architecture [9]. Arithmetic and logical instructions (`add`, `sub`, `mul`, `and`, `orr`, `bic`, `eor`, `lsl`, `lsr`) operate strictly on the sixteen 32-bit general-purpose registers (`r0`-`r15`), while all RAM and peripheral accesses pass exclusively through explicit load and store instructions (`ldr`, `str`, `ldrb`, `strb`). Registers `r0`-`r3` pass function arguments and return values, `r4`-`r11` hold preserved local or global state, `r13` (`sp`) is the stack pointer, `r14` (`lr`) holds the subroutine return address saved by `bl` and restored by `bx lr`, and `r15` (`pc`) is the program counter [3].

**CPSR Condition Flags and Multicore Startup.** ARMv7 tracks instruction outcomes in the Current Program Status Register (CPSR) through four condition flags: Negative (`N`), Zero (`Z`), Carry (`C`), and Signed Overflow (`V`) [3], [9]. Instructions with the `s` suffix (`adds`, `subs`, `ands`) or comparison instructions (`cmp`, `tst`) update these flags, allowing subsequent branch instructions to control execution flow without extra flag registers. Specifically, `beq`/`bne` test `Z`, `bge` tests `N == V` for signed comparisons, `bhi`/`bcc`/`bcs` test unsigned magnitude bounds via `C` and `Z`, and `bvs` branches immediately when `V = 1` indicates signed 32-bit overflow. Because the BCM2837 boots all four cores simultaneously, the startup code reads the Multiprocessor Affinity Register (`MPIDR`) through Coprocessor 15 (`mrc p15, 0, r0, c0, c0, 5`), masks the lowest two CPU ID bits (`ands r0, #3`), and branches Cores 1 through 3 to `CoreLoop`, ensuring single-core deterministic access to RAM and GPIO without race conditions [3], [7].

**Memory-Mapped I/O (MMIO) on BCM2837.** Unlike architectures that use dedicated port I/O instructions, ARM maps all hardware peripherals into the normal 32-bit physical address space starting at `BASE = 0x3F000000` on Raspberry Pi 2B/3B [2]. Writing to or reading from a peripheral register is therefore a standard `str` or `ldr` instruction targeting a fixed offset from `BASE`:
- GPIO Controller (`BASE + 0x200000`): Function Select registers `GPFSEL0` (`+0x00`), `GPFSEL1` (`+0x04`), and `GPFSEL2` (`+0x08`) assign three bits per pin (`000` = Input, `001` = Output). Output Set `GPSET0` (`+0x1C` / `+28`) drives selected pins to 3.3 V, Output Clear `GPCLR0` (`+0x28` / `+40`) drives them to 0 V, and Pin Level `GPLEV0` (`+0x34` / `+52`) reads the live logic state of GPIO 0 through 31 in a single 32-bit word [2]. Internal pull-up resistors (~50 kOhm) are latched through `GPPUD` (`+0x94`) and `GPPUDCLK0` (`+0x98`) using the six-step 150-cycle hold sequence specified in BCM2835 Datasheet Section 6.1 [2].
- System Timer (`BASE + 0x003000`): Contains a free-running 64-bit counter clocked at 1 MHz (`CLO` at `+0x04`, `CHI` at `+0x08`), where each tick equals exactly 1 microsecond [2]. The unmodified course subroutine `TIMER` (`timer2_2Param.asm`) reads this counter via `ldrd` and loops until the target microsecond interval elapses, providing clock-speed-independent timing for both HDMI startup settling (500 ms) and joystick debouncing (150 ms).

**VideoCore IV Mailbox Property Interface.** The ARM CPU does not drive the HDMI port directly. Instead, `FBinit8.asm` places a 16-byte-aligned property tag buffer (`FB_STRUCT`) in RAM and passes its GPU bus address (`addr | 0xC0000000`) plus channel number `8` (`MAIL_TAGS`) to the Mailbox Write register (`BASE + 0xB880 + 0x20`) [4]. Before writing, the driver polls bit 31 of Mailbox `STATUS` (`-8` bytes from write) until the mailbox is not full; after writing, it polls bit 30 until the GPU posts a reply, drains the read register (`-32` bytes), and retrieves the allocated framebuffer base address (`FB_POINTER`). Masking the top two bits (`and r0, 0x3FFFFFFF`) converts the GPU bus address (`0xCXXXXXXX`) back into an ARM physical address (`0x3XXXXXXX`) [4], [7].

**Physical Hardware Components.** The hardware platform consists of three off-the-shelf items:
- Raspberry Pi 3 Model B V1.2: Broadcom BCM2837 SoC, 1 GB LPDDR2 RAM, full-size HDMI output, microSD boot slot, and a 40-pin 3.3 V GPIO header (**Figure 2**) [1].
- KY-023 Dual-Axis Analog Joystick Module: Contains two perpendicular 10 kOhm linear potentiometers (`VRx`, `VRy`) mechanically centered by a spring and a normally open tactile switch (`SW`) actuated by pressing the thumbstick straight down (**Figure 3**).
- Standard HDMI Display and 5 V Micro-USB Power Supply: Displays the 640x480 8-bit video signal generated by the VideoCore GPU.

*[Insert Figure 2: Raspberry Pi 3 Model B V1.2 board and 40-pin GPIO header]*  
**Figure 2.** Raspberry Pi 3 Model B V1.2 board and 40-pin GPIO header layout.

*[Insert Figure 3: KY-023 dual-axis analog joystick module]*  
**Figure 3.** KY-023 dual-axis analog joystick module.

### 2.3 Circuit Connection and Two-Phase Polarity Reversal

A standard wiring of the KY-023 connects its `+5V` pin to a fixed supply rail and `GND` to ground. Under fixed power on a Raspberry Pi, which has no built-in ADC, a digital GPIO pin connected to `VRx` can only distinguish one extreme of travel (`0 V` = logic `0`) from the resting midpoint (`~1.65 V`) and the opposite extreme (`3.3 V` = logic `1`). That limitation normally restricts a directly wired joystick to two directions (one per axis) unless an external ADC chip such as the MCP3008 is added.

To read all four directions plus the center button using only five direct wires and zero extra components, this project uses a two-phase polarity-reversal method. Instead of connecting the joystick supply rails to fixed power headers, the KY-023 `+5V` and `GND` pins are connected to two 3.3 V GPIO output pins: `GPIO24` (Pin 18) and `GPIO25` (Pin 22). No connection is made to Pin 2 or Pin 4 (5 V), keeping all signals strictly within the 3.3 V electrical domain of the BCM2837 [2].

The electrical safety and digital threshold behavior follow directly from Ohm's law and the BCM2835/2837 datasheet:
- Current draw: The two 10 kOhm potentiometers sit in parallel across `GPIO24` and `GPIO25`, forming an equivalent bridge resistance of `R_eq = (10 kOhm * 10 kOhm) / (10 kOhm + 10 kOhm) = 5 kOhm`. Driven at 3.3 V, the total bridge current is `I = 3.3 V / 5 kOhm = 0.66 mA`, which is less than 5% of the `16 mA` safe drive limit of a single Raspberry Pi GPIO pin [2].
- Resting midpoint bias: With internal pull-up resistors (`R_pull ~ 50 kOhm`) enabled on `GPIO10` (`VRx`) and `GPIO11` (`VRy`), the wiper sits at the center of a 10 kOhm divider (`5 kOhm` to the high rail and `5 kOhm` to the low rail), with `50 kOhm` in parallel to the 3.3 V upper branch. The resulting resting voltage is approximately `V_rest = 3.3 V * (5 / (5 + (5 || 50))) ≈ 1.73 V`. On BCM2837 3.3 V GPIO inputs, the guaranteed logic-low ceiling is `V_IL <= 0.9 V` and the logic-high floor is `V_IH >= 1.6 V` [2]. Because `1.73 V > 1.6 V`, both axes read a stable logic `1` whenever the stick rests at center in either polarity phase.
- Active-low tilt detection: When the user pushes the stick fully toward whichever rail is currently driven to `0 V`, the wiper resistance to ground drops near zero and the pin voltage falls below `0.9 V`, producing a clean logic `0`.

During each pass of the main loop, the firmware executes two short sensing phases across the five GPIO lines summarized in **Table 1** and illustrated in **Figure 4**:
- Phase 1 (Normal Polarity): `joy_set_p1` drives `GPIO24 = HIGH (3.3 V)` via `GPSET0` and `GPIO25 = LOW (0 V)` via `GPCLR0`, waits 800 loop iterations for voltage settling, and reads `GPLEV0`. A falling edge (`1 -> 0`) on `GPIO10` (`VRx`) triggers Left, `GPIO11` (`VRy`) triggers Up, and `GPIO9` (`SW`) selects the focused key.
- Phase 2 (Reversed Polarity): `joy_set_p2` swaps the drive rails so `GPIO24 = LOW (0 V)` and `GPIO25 = HIGH (3.3 V)`, waits for settling, reads `GPLEV0`, and restores Phase 1. A falling edge (`1 -> 0`) on `GPIO10` now detects Right, and `GPIO11` detects Down.

| Joystick Pin | Raspberry Pi 3B Pin | Header Position (from top DISPLAY edge) | Function |
|---|---|---|---|
| `+5V` | Pin 18 (`GPIO24`) | Row 9, outer column | Output: polarity drive (3.3 V / 0 V) |
| `VRx` | Pin 19 (`GPIO10`) | Row 10, inner column | Input with pull-up: Left / Right |
| `SW` | Pin 21 (`GPIO9`) | Row 11, inner column | Input with pull-up: Press to select key |
| `GND` | Pin 22 (`GPIO25`) | Row 11, outer column | Output: polarity drive (0 V / 3.3 V) |
| `VRy` | Pin 23 (`GPIO11`) | Row 12, inner column | Input with pull-up: Up / Down |

**Table 1.** Five-wire GPIO circuit connection table.

*[Insert Figure 4: 5-wire schematic mapping KY-023 pins to Raspberry Pi 3B Pins 18, 19, 21, 22, 23]*  
**Figure 4.** Five-wire GPIO connection diagram between Raspberry Pi 3 Model B and KY-023.

### 2.4 QEMU Emulation Setup

Before deploying compiled binaries onto a microSD card and physical Raspberry Pi hardware, QEMU (`qemu-system-arm` v11.2.0) with the `raspi2b` machine model provides a fast, repeatable bare-metal test platform [6]. The `raspi2b` machine emulates the BCM2836/BCM2837 peripheral base at `0x3F000000`, the VideoCore Mailbox Property Interface for 640x480 8-bit framebuffer allocation, the 1 MHz System Timer, and 32-bit ARMv7 execution.

One subtle boot detail arises when running flat bare-metal binaries on QEMU 11.2.0: passing a raw `.img` file via `-kernel` causes QEMU to load it at `0x10000` (the Linux zImage default) instead of `0x8000` (where our `org $8000` expects all labels and data tables to reside), resulting in a black screen. Using QEMU's generic `loader` device forces exact raw placement and sets Core 0's reset PC directly to `0x8000`:

```
qemu-system-arm -M raspi2b -device loader,file=Src\kernel7.img,addr=0x8000,force-raw=on -device loader,addr=0x8000,cpu-num=0
```

This same bare-metal QEMU loader also allows running an automated ARMv7 unit-test harness (`test_decimal.img`) that directly includes `Src/math.asm` and `Src/display.asm`, executes fixed-point arithmetic and formatting routines on emulated Cortex cores, writes PASS/FAIL tokens and formatted strings to physical RAM (`0x20000`), and reads them back deterministically via `pmemsave`. **Figure 5** shows the verified QEMU boot output of the updated `Src/kernel7.img`, confirming the 640x480 framebuffer, 2-line LCD box, 19-key keypad with the `.` decimal key beside `=`, and rounded `'0'` glyph.

*[Insert Figure 5: QEMU raspi2b screendump showing 640x480 framebuffer and 19-key keypad with decimal point]*  
**Figure 5.** QEMU raspi2b verification showing the 640x480 framebuffer interface and 19-key decimal keypad layout.

---

## III. Software Design

### 3.1 Software Architecture

The software in `Src/` is organized into six modular FASMARM assembly files plus `config.txt` (**Figure 6**), matching the modular `include` structure taught in the course labs (`CHAR4-DIY_KBD` and `DrawPixel-example`) [7]. When assembled with `FASMARM.EXE`, `kernel7.asm` pulls in all five companion modules and emits a single flat bare-metal image (`kernel7.img`) of 13,184 bytes (~12.9 KB):

- `kernel7.asm`: Entry point (`org $8000`), multicore parking (`CoreLoop`), stack and framebuffer initialization, GPIO setup and internal pull-up sequence, two-phase polarity-reversal scanning (`joy_set_p1`/`joy_set_p2`), 150 ms timer debounce, calculator finite state machine (`press`, `eval_binary`), low-level 8BPP drawing routines (`drawbig`, `fill`, `putch`, `draw_key`, `paint_all`), `StateBase`, and the 19-byte navigation tables (`NavLeft`, `NavRight`, `NavUp`, `NavDown`).
- `FBinit8.asm`: Based on the course `DrawPixel-example/FBinit8.asm`, updated with the GPU `$C0000000` bus-address alias, Mailbox `STATUS` handshake (`mb_full`/`mb_empty`), and a 4-color `Set_Palette` tag (`black`, `white`, `gray`, `orange`).
- `timer2_2Param.asm`: Byte-for-byte identical copy (`SHA-256: a474d41dc5e7`, 349 bytes) of the course laboratory `TIMER` subroutine.
- `math.asm`: Pure integer ARMv7 fixed-point decimal engine (`SCALE = 10,000`) implementing `Op_Add`, `Op_Sub`, `Op_Mul`, `UDiv32`, `Op_Div`, `Append_Fixed_Digit`, and `Backspace_Fixed`.
- `display.asm`: Unsigned integer conversion (`UIntToStr`), dual-mode fixed-point string formatting (`FixedToStr`), string rendering (`Draw_Str`), and 2-line LCD refresh (`Draw_Display`).
- `Font8x8.asm`: Course 8x8 bitmap font by Peter Lemon (Krom), keeping 255 characters untouched and refining only the 6 bitmap rows of `'0'` (`$30`) to remove the diagonal slash for readability.

To maintain strict alignment with classroom instruction, the entire `Src/` codebase uses only 33 basic ARMv7 mnemonics. Twenty-four of those mnemonics appear verbatim in the teacher's reference labs, and the remaining nine (`adds`, `ands`, `bcc`, `bcs`, `bge`, `bhi`, `bvs`, `eor`, `mrc`) are standard introductory ARMv7 instructions for flag-setting arithmetic, conditional branching, XOR sign checks, and the `MPIDR` multicore read (already present in commented form in `DrawPixel-example/kernel7.asm`). **Table 2** summarizes this alignment.

*[Insert Figure 6: Software module dependency diagram]*  
**Figure 6.** Software architecture and module dependency of the bare-metal program.

| Instruction Category | Mnemonics Used in `Src/` | Reference Origin |
|---|---|---|
| Core Data & Memory (24) | `add`, `and`, `beq`, `bic`, `bl`, `bls`, `bne`, `bx`, `cmp`, `ldr`, `ldrb`, `ldrd`, `lsl`, `lsr`, `mov`, `mul`, `orr`, `pop`, `push`, `str`, `strb`, `sub`, `subs`, `tst` | Used verbatim in course lab samples (`CHAR4-DIY_KBD`, `DrawPixel-example`, `OK04-Input`) |
| Basic Flags, Branches & Core ID (9) | `adds`, `ands`, `bcc`, `bcs`, `bge`, `bhi`, `bvs`, `eor`, `mrc` | ARMv7-A introductory data processing, NZCV branches, and `DrawPixel-example` lines 25-26 |
| Excluded Advanced Features | Zero `sdiv`/`udiv`, zero `smull`, zero VFP/FPU, zero MMU/cache control | Strictly omitted to stay within basic class syllabus |

**Table 2.** Basic ARMv7 instruction set alignment with course laboratory samples.

### 3.2 Memory and State Layout

Bare-metal ARM programs must define their own memory map explicitly. The binary loads at `0x8000` (`org $8000`), and the full-descending stack pointer starts at `sp = 0x1000`, leaving 4 KB of clean stack space below the executable code. Three callee-saved registers hold global pointers throughout program execution to minimize redundant address reconstruction: `r7` stores the 32-bit physical framebuffer address, `r9` stores the base address of `StateBase`, and `r10` stores the GPIO peripheral base (`0x3F200000`).

All runtime calculator variables reside in a contiguous 14-word (56-byte) aligned table named `StateBase` in RAM (**Table 3**). Using a unified fixed-point scaling factor (`SCALE = 10,000`) eliminates the need for separate integer and fractional result fields; `ST_VAL_A`, `ST_VAL_B`, and `ST_RES` all share the exact same representation. Two dedicated editing flags (`ST_DOT` and `ST_NEG`) track live decimal entry and negative-zero prefixes for whichever operand is actively being edited.

| Offset | Symbol | Size | Purpose |
|---|---|---|---|
| 0 | `ST_VAL_A` | 4 bytes | First signed fixed-point operand (`A * 10000`) |
| 4 | `ST_VAL_B` | 4 bytes | Second signed fixed-point operand (`B * 10000`) |
| 8 | `ST_OP` | 4 bytes | Active operator code (`0`=none, `1`=`+`, `2`=`-`, `3`=`*`, `4`=`/`) |
| 12 | `ST_RES` | 4 bytes | Computed signed fixed-point result (`Res * 10000`) |
| 16 | `ST_ERR` | 4 bytes | Error code (`0`=OK, `1`=DIV BY 0, `2`=OVERFLOW) |
| 20 | `ST_PH` | 4 bytes | Calculator phase (`0`=enter A, `1`=enter B, `2`=show result/error) |
| 24 | `ST_HAS_B` | 4 bytes | `1` once at least one digit, `.`, or `N` is entered for B |
| 28 | `ST_ONCE` | 4 bytes | `1` after initial full keypad and LCD paint completes |
| 32 | `ST_WAS` | 4 bytes | Previously focused key index (`0`-`18`) for partial border erase |
| 36 | `ST_PREV` | 4 bytes | Previous `GPLEV0` sample in Phase 1 (falling-edge detection) |
| 40 | `ST_SEL` | 4 bytes | Currently focused key index (`0`-`18`, boots on index `4` = `'7'`) |
| 44 | `ST_DOT` | 4 bytes | Live decimal entry state (`0`=integer, `1`=just pressed `.`, `2`-`5`=1-4 decimal digits) |
| 48 | `ST_NEG` | 4 bytes | Active sign flag (`0`=non-negative, `1`=negative, supports typing `-0.25`) |
| 52 | `ST_PREV2` | 4 bytes | Previous `GPLEV0` sample in Phase 2 (falling-edge detection) |

**Table 3.** StateBase memory layout in RAM.

The calculator operates as a three-phase finite state machine:
- Phase 0 (`ST_PH = 0`): The user enters operand A using digits `0`-`9`, decimal point `.`, sign toggle `N`, or backspace `<`. Pressing an operator (`+`, `-`, `*`, `/`) saves `ST_OP`, resets `ST_VAL_B`, `ST_HAS_B`, `ST_DOT`, and `ST_NEG` to `0`, and enters Phase 1.
- Phase 1 (`ST_PH = 1`): The user enters operand B. Pressing `=` evaluates `ValA <op> ValB` and moves to Phase 2. Pressing another operator while `ST_HAS_B = 1` evaluates the current expression immediately, copies the exact fixed-point `ST_RES` into `ST_VAL_A`, and starts the next chained operation.
- Phase 2 (`ST_PH = 2`): Displays the expression on Line 1 and the formatted fixed-point result (or error message) on Line 2. Pressing an operator chains directly from the full decimal `ST_RES` (for example, `11 / 8 = 1.375`, then `+ 0.625 = 2`); pressing a digit or `.` starts a fresh calculation cleanly.

To handle the irregular 19-key 4x5 layout where `'0'` spans two columns (`cols 0-1`, 144 px wide), `'.'` occupies `col 2` (64 px), and `'='` occupies `col 3` (64 px), four 19-byte lookup tables (`NavLeft`, `NavRight`, `NavUp`, `NavDown`) map every key index to its neighbor in constant `O(1)` time via a single `ldrb` instruction (**Table 4**).

| Row | Key Indices and Labels | Down Transition (`NavDown`) | Up Transition (`NavUp`) |
|---|---|---|---|
| Row 0 | `0:'C'`, `1:'<'`, `2:'N'`, `3:'/'` | `4, 5, 6, 7` | `16, 16, 17, 18` |
| Row 1 | `4:'7'`, `5:'8'`, `6:'9'`, `7:'*'` | `8, 9, 10, 11` | `0, 1, 2, 3` |
| Row 2 | `8:'4'`, `9:'5'`, `10:'6'`, `11:'-'` | `12, 13, 14, 15` | `4, 5, 6, 7` |
| Row 3 | `12:'1'`, `13:'2'`, `14:'3'`, `15:'+'` | `16, 16, 17, 18` | `8, 9, 10, 11` |
| Row 4 | `16:'0'` (cols 0-1), `17:'.'` (col 2), `18:'='` (col 3) | `0, 2, 3` | `12, 14, 15` |

**Table 4.** Nineteen-key 4x5 keypad mapping and four-direction navigation tables.

### 3.3 Fixed-Point Decimal Representation and Arithmetic Algorithms

A central topic in Computer Architecture is how binary integer hardware represents real numbers when hardware floating-point units are unavailable or disabled [9]. IEEE-754 binary floating-point stores a sign, biased exponent, and binary mantissa, which provides wide dynamic range but requires complex software normalization routines in bare-metal assembly and introduces base-2 rounding artifacts on base-10 decimals (such as `0.1 + 0.2 = 0.30000000000000004`). For a decimal handheld calculator, **base-10 fixed-point arithmetic** offers a direct, exact alternative.

In our implementation (`Src/math.asm`), every real number `x` is stored as a signed 32-bit two's complement integer `V = trunc(x * 10,000)` using a fixed decimal scaling factor `SCALE = 10,000` (`0x2710`). Under this encoding, `1.5` is stored as `15000`, `1.375` as `13750`, `-0.25` as `-2500`, and `3` as `30000`. Because signed 32-bit two's complement covers `[-2,147,483,648, +2,147,483,647]`, explicitly excluding `INT_MIN` (`0x80000000`) gives a symmetric range from `-214,748.3647` to `+214,748.3647` so taking the absolute value `|V| = 0 - V` can never overflow.

**Addition and Subtraction (`Op_Add`, `Op_Sub`).** Because both operands share the same scaling factor `10,000`, fixed-point addition and subtraction reduce directly to native 32-bit signed integer instructions:

```
V_res = V_a + V_b   (adds r0, r0, r1; bvs add_ovfl)
V_res = V_a - V_b   (subs r0, r0, r1; bvs sub_ovfl)
```

If the hardware CPSR overflow flag `V` is set (`bvs`) or the result lands on `0x80000000`, the routine returns error code `2` (`ERR: OVERFLOW`). Otherwise the exact decimal sum or difference is produced in a single cycle without rounding error.

**Overflow-Safe Fixed-Point Multiplication Without `smull` (`Op_Mul`).** Multiplying two scaled values directly computes `(a * 10,000) * (b * 10,000) = a * b * 10^8`, which overflows a 32-bit register even for small inputs such as `50 * 50`. To keep the code strictly within 32-bit basic ARMv7 instructions without using `smull`, `Op_Mul` extracts the combined sign via `eor r9, r0, r1`, takes `|a|` and `|b|`, and splits each magnitude into its integer and 4-digit fractional parts using `UDiv32(..., 10000)`:

```
|a| = a_int * 10000 + a_frac    (0 <= a_int <= 214748,  0 <= a_frac <= 9999)
|b| = b_int * 10000 + b_frac    (0 <= b_int <= 214748,  0 <= b_frac <= 9999)
```

Expanding `(|a| * |b|) / 10000` algebraically yields four non-negative terms:

```
|a * b| / 10000 = (a_frac * b_frac) / 10000
                + (a_int * b_frac)
                + (b_int * a_frac)
                + (a_int * b_int * 10000)
```

Each term has a strict mathematical upper bound that prevents silent 32-bit wraparound:
1. `a_frac * b_frac <= 9,999 * 9,999 = 99,980,001 < 10^8`, so it can never overflow a 32-bit register before dividing by `10,000`.
2. `a_int * b_frac <= 214,748 * 9,999 = 2,147,265,252 < INT_MAX`, and symmetrically `b_int * a_frac < INT_MAX`, so neither cross-term can overflow `mul`; adding each into the accumulator uses `adds` + `bvs`.
3. Before multiplying the integer parts, the routine verifies `a_int <= UDiv32(214748, b_int)`. If `a_int` exceeds that limit, `Op_Mul` branches immediately to `mul_ovfl`. Otherwise `a_int * b_int <= 214,748`, guaranteeing `(a_int * b_int) * 10,000 <= 2,147,480,000 < INT_MAX`.

For example, `1.5 * 2.5` (`a_int=1, a_frac=5000, b_int=2, b_frac=5000`) evaluates as `2500 + 5000 + 10000 + 20000 = 37500`, which formats as `3.75`. Similarly, `0.1 * 0.2` (`a_frac=1000, b_frac=2000`) evaluates as `(1000 * 2000) / 10000 = 200`, formatting as `0.02`.

**Binary Long Division (`UDiv32`) and Fixed-Point Division (`Op_Div`).** Because basic ARMv7 labs omit hardware division (`udiv`/`sdiv`), `UDiv32` implements classic restoring binary long division [9]. First, it aligns the divisor `r4` upward by shifting left (`lsl #1`) alongside a quotient bit mask `r3` until `r4 >= r0` or bit 31 is set. Second, it loops rightward (`lsr #1`): whenever `r0 >= r4`, it subtracts `r4` from `r0` and adds `r3` to the quotient `r2`. After at most 32 iterations, `r0` holds the unsigned quotient and `r1` holds the exact remainder.

In `Op_Div`, when `b == 0` the routine immediately returns error code `1` (`ERR: DIV BY 0`). Otherwise, because both `|a|` and `|b|` carry the same `10,000` scale factor, calling `UDiv32(|a|, |b|)` directly produces the exact integer quotient `q0` and remainder `rem` of the true division `a / b` (the two `10,000` factors cancel). If `q0 > 214,748`, the routine returns `ERR: OVERFLOW`. Next, if `rem != 0`, `Op_Div` executes four decimal-extraction iterations: each iteration computes `rem = rem * 10`, divides by `|b|` via `UDiv32` to obtain the next decimal digit (`0`-`9`), and shifts the digit into `frac = frac * 10 + digit`. When `|b| >= 0x10000000` (~268 million), both `rem` and `|b|` are shifted right by 4 bits (`lsr #4`) before the loop so `rem * 10` never overflows 32 bits. Finally, `q0 * 10,000 + frac` is checked with `adds` + `bvs` and given the XOR sign from `eor r4, r0, r1`.

Tracing `11 / 8` (`a = 110000, b = 80000`): `UDiv32(110000, 80000)` returns `q0 = 1, rem = 30000`. Four decimal steps compute `300000/80000 = 3 (r=60000)`, `600000/80000 = 7 (r=40000)`, `400000/80000 = 5 (r=0)`, and `0/80000 = 0`, producing `frac = 3750` and fixed-point result `13750` (`1.375`). Tracing `1.5 / 0.5` (`a = 15000, b = 5000`) returns `q0 = 3, rem = 0`, yielding `30000` (`3`).

**Live Decimal Entry and Backspace (`Append_Fixed_Digit`, `Backspace_Fixed`).** When `ST_DOT == 0` (integer mode), `Append_Fixed_Digit` extracts `int_part = |Val| / 10000`, verifies `int_part <= 21474` (and `digit <= 8` when `int_part == 21474`), and stores `(int_part * 10 + digit) * 10000`. Once the user presses `.`, `ST_DOT` becomes `1`. Subsequent digits multiply by decreasing decimal weights (`1000`, `100`, `10`, `1` for `ST_DOT = 1, 2, 3, 4`), add into `|Val|` with `adds` + `bvs`, and increment `ST_DOT` up to `5`. When `<` (backspace) is pressed in decimal mode (`ST_DOT = 2..5`), `Backspace_Fixed` removes the last entered decimal digit cleanly with `(|Val| / step) * step` where `step` is `10000, 1000, 100, 10`, and decrements `ST_DOT`. Pressing `<` at `ST_DOT = 1` removes the decimal point (`ST_DOT = 0`); pressing `<` in integer mode divides the integer part by `10` and clears `ST_NEG` if the value reaches `0`.

### 3.4 Framebuffer Graphics and User Interface

The display subsystem writes pixels directly to linear framebuffer RAM allocated at 640x480 with 8 bits per pixel (1 byte per pixel, 307,200 bytes total). Any pixel coordinate `(x, y)` maps linearly to physical memory using the formula:

```
Pixel_Address = FB_Base + (y * 640) + x
```

`FBinit8.asm` configures four 32-bit `AABBGGRR` entries in the GPU hardware palette: index `0` is black (`$00000000`, screen background), index `1` is white (`$FFFFFFFF`, text and selection frame), index `2` is dark gray (`$FF333333`, LCD panel and digit/utility/decimal keys), and index `3` is orange (`$FF0A9FFF`, right-hand operator column `/`, `*`, `-`, `+`, `=`).

Each glyph from `Font8x8.asm` occupies 64 bytes (`8x8` pixel indices). To make numbers and operators comfortable to read from classroom viewing distance on an HDMI television, `drawbig` scales every foreground pixel into a `2x2` block (producing crisp `16x16` characters) while skipping background index `0` pixels so characters sit transparently over gray or orange key surfaces.

To eliminate screen flicker, `paint_all` draws the full LCD and all 19 keys only once on startup (`ST_ONCE = 0 -> 1`). Thereafter, moving the joystick repaints only two rectangles: the previously focused key (`ST_WAS`) with a black 4-pixel outer border (`r8 = 0`) and the newly focused key (`ST_SEL`) with a white 4-pixel outer border (`r8 = 1`). The LCD display box (`x = 168..472`, `y = 12..76`, 18 characters per line starting at `x = 176`) uses a single unified formatter `FixedToStr`:
- In **live typing mode** (`dot_mode` in `1..5`), `FixedToStr` prints the decimal point and preserves the exact number of fractional digits typed so far, so typing `1`, `.`, `0`, `5` visibly progresses through `1` -> `1.` -> `1.0` -> `1.05` and pressing `<` steps cleanly back through `1.0` -> `1.` -> `1`.
- In **auto-trim mode** (`dot_mode == 0`, used for finished operands and Phase 2 results), `FixedToStr` omits `.` when `frac_part == 0` and trims trailing zeros from right to left (`3750 -> 375`, rendering `1.375`, `-0.25`, `3.75`, or `3`).
- During Phase 0 and Phase 1, the entire active expression (`1.5 + 2.25`) stays on one unbroken top line (Line 1, `y = 20`). Once `=` is pressed, Line 1 shows `1.5 + 2.25 =` and Line 2 (`y = 48`) displays `3.75`.

---

## IV. Implementation

### 4.1 Bare-Metal Build and SD Card Setup

The project compiles directly on Windows using Flat Assembler for ARM (`FASMARM.EXE` v1.43) with a single command [5]:

```
FASMARM.EXE Src\kernel7.asm Src\kernel7.img
```

The assembler completes in two passes and produces a 13,184-byte flat ARMv7 binary (`kernel7.img`) with zero errors or external linker steps. To boot on a real Raspberry Pi 3 Model B, the root directory of a FAT32-formatted microSD card requires only four files:

1. `bootcode.bin` (from the course `Resources/2B-3B` firmware folder)
2. `start.elf` (from the course `Resources/2B-3B` firmware folder)
3. `Src/config.txt` containing `arm_64bit=0`, `kernel=kernel7.img`, and `disable_overscan=1` [8]
4. `Src/kernel7.img`

### 4.2 Hardware Assembly

Five female-to-female jumper wires connect the KY-023 joystick directly to Pins 18, 19, 21, 22, and 23 on the Raspberry Pi 3B 40-pin GPIO header (Rows 9 through 12 counted from the DISPLAY edge). No breadboard, external resistor, ADC chip, or 5 V pin is used. Before applying power, each pin position was verified visually against the header map to confirm that Pins 2 and 4 (5 V) remained completely unconnected. **Figure 7** shows the assembled physical prototype wired to the HDMI display cable.

*[Insert Figure 7: Real photo of assembled Raspberry Pi 3B wired to KY-023 joystick with 5 wires and HDMI]*  
**Figure 7.** Assembled hardware prototype connecting Raspberry Pi 3 Model B, KY-023 joystick (5 wires), and HDMI cable.

### 4.3 HDMI Display Result

When powered on with an HDMI monitor connected, the Raspberry Pi 3B boots directly into the calculator interface in under two seconds without any operating system splash screen or terminal text. Tilting the KY-023 joystick moves the white selection frame across all 19 keys in four directions (left, right, up, down) without flicker, and pressing the thumbstick straight down selects digits, the decimal point `.`, operators, and control keys cleanly.

**Figure 8** shows the live classroom demonstration on the physical Raspberry Pi 3 Model B and HDMI television computing `56 - 23 = 33`. **Figure 9** and **Figure 10** show pixel-accurate 640x480 framebuffer renders generated directly from `Src/Font8x8.asm` and the 19-key layout geometry for fixed-point decimal addition (`1.5 + 2.25 = 3.75`) and fixed-point decimal division (`11 / 8 = 1.375`).

*[Insert Figure 8: Real classroom demo photo showing HDMI TV displaying 56 - 23 = 33]*  
**Figure 8.** Live classroom demonstration on the HDMI monitor displaying 56 - 23 = 33 while controlled by the KY-023 joystick.

*[Insert Figure 9: Framebuffer output showing 1.5 + 2.25 = 3.75 on the 19-key keypad]*  
**Figure 9.** Framebuffer output of fixed-point decimal addition displaying 1.5 + 2.25 = 3.75 on the 19-key keypad.

*[Insert Figure 10: Framebuffer output showing 11 / 8 = 1.375 on the 19-key keypad]*  
**Figure 10.** Framebuffer output of fixed-point decimal division displaying 11 / 8 = 1.375 with trailing-zero trimming.

### 4.4 Input Scanning and Debounce Implementation

The main loop (`run`) alternates between Phase 1 (`joy_set_p1`) and Phase 2 (`joy_set_p2`) and stores separate previous-sample words (`ST_PREV` and `ST_PREV2`) so each phase performs independent falling-edge detection (`prev_bit == 1` and `curr_bit == 0`). Detecting falling edges rather than static levels prevents repeated cursor jumps while the user holds the thumbstick down. Whenever any direction move or button click sets the activity flag `r8 = 1`, the loop updates only the affected key tiles or LCD bar and then invokes the course `TIMER` routine for `150,000` microseconds (150 ms) to suppress mechanical switch bounce and potentiometer transition noise.

### 4.5 Fixed-Point Arithmetic and Error-Handling Implementation

When `=` is pressed in Phase 1 (or when a chained operator triggers intermediate evaluation), `eval_binary` loads `ST_VAL_A`, `ST_VAL_B`, and `ST_OP` and dispatches to `Op_Add`, `Op_Sub`, `Op_Mul`, or `Op_Div`. All four routines return their result in `r0` and error status in `r1` (`0` = OK, `1` = divide by zero, `2` = overflow). On `r1 == 0`, `ST_RES` stores the exact fixed-point value and `Draw_Display` renders the full expression on Line 1 and the trimmed decimal result on Line 2. On `r1 == 1` or `r1 == 2`, `Draw_Display` prints `ERR: DIV BY 0` or `ERR: OVERFLOW` on Line 1 and `PRESS C TO CLEAR` on Line 2. Error states block further chained calculations until the user clears the calculator with `C`, `<`, or starts typing a new number.

---

## V. Experimental Results

Verification was performed across two environments: live physical testing on a Raspberry Pi 3 Model B V1.2 connected to a classroom HDMI television (with the 5-wire KY-023 joystick), and automated bare-metal ARMv7 execution inside QEMU `raspi2b`.

For the updated fixed-point decimal engine (`Src/math.asm` and `Src/display.asm`), an automated bare-metal ARMv7 test harness (`test_decimal.img`, 3,616 bytes) was compiled with FASMARM v1.43 and executed directly at `0x8000` inside QEMU `raspi2b`. The test binary ran 15 fixed-point arithmetic and guard checks plus 7 live typing, backspace, and `FixedToStr` formatting checks, writing its pass trace to physical RAM `0x20000`. Reading back memory via QEMU `pmemsave` produced the exact expected string `PPPPPPPPPPPPPPP[1.05][1.0][1.][1][-0.25][1.375][3]OK` (15/15 numeric checks passed and 7/7 string checks exact, zero failures). **Table 5** consolidates all hardware and QEMU experimental test cases.

| ID | Test Case | Input Sequence | Expected Line 1 | Expected Line 2 | Platform | Status |
|---|---|---|---|---|---|---|
| TC01 | Boot and 19-key UI | Power on | `0` | (blank) | QEMU & Pi 3B | Pass |
| TC02 | 4-direction joystick | Tilt Left, Right, Up, Down | `0` | (blank) | Live Pi 3B | Pass |
| TC03 | Multi-digit subtraction | `56 - 23 =` | `56 - 23 =` | `33` | Live Pi 3B | Pass |
| TC04 | Exact division | `6 / 3 =` | `6 / 3 =` | `2` | Live Pi 3B | Pass |
| TC05 | Multiplication and chain | `5 * 5 =` then `- 6 =` | `25 - 6 =` | `19` | Live Pi 3B | Pass |
| TC06 | Integer backspace | `88` then `<` | `8` | (blank) | Live Pi 3B | Pass |
| TC07 | Decimal addition | `1.5 + 2.25 =` | `1.5 + 2.25 =` | `3.75` | QEMU ARMv7 | Pass |
| TC08 | Decimal subtraction | `5.5 - 1.25 =` | `5.5 - 1.25 =` | `4.25` | QEMU ARMv7 | Pass |
| TC09 | Decimal multiplication | `1.5 * 2.5 =` | `1.5 * 2.5 =` | `3.75` | QEMU ARMv7 | Pass |
| TC10 | Small decimal product | `0.1 * 0.2 =` | `0.1 * 0.2 =` | `0.02` | QEMU ARMv7 | Pass |
| TC11 | Negative decimal product | `1.5 N * 2.5 =` | `-1.5 * 2.5 =` | `-3.75` | QEMU ARMv7 | Pass |
| TC12 | 4-decimal division | `11 / 8 =` | `11 / 8 =` | `1.375` | QEMU ARMv7 | Pass |
| TC13 | Decimal divisor | `1.5 / 0.5 =` | `1.5 / 0.5 =` | `3` | QEMU ARMv7 | Pass |
| TC14 | Negative sub-unit result | `1 N / 4 =` then `+ 0.5 =` | `-0.25 + 0.5 =` | `0.25` | QEMU ARMv7 | Pass |
| TC15 | Repeating decimal | `10 / 3 =` | `10 / 3 =` | `3.3333` | QEMU ARMv7 | Pass |
| TC16 | Chained decimal result | `11 / 8 =` then `+ 0.625 =` | `1.375 + 0.625 =` | `2` | QEMU ARMv7 | Pass |
| TC17 | Decimal typing & `<` | `1 . 0 5` then `< < <` | `1.05` -> `1.0` -> `1.` -> `1` | (blank) | QEMU ARMv7 | Pass |
| TC18 | Zero & overflow guards | `9 / 0 =`; `200000 * 10 =`; `100 / 0.0001 =` | `ERR: DIV BY 0` / `ERR: OVERFLOW` | `PRESS C TO CLEAR` | QEMU ARMv7 | Pass |

**Table 5.** Experimental test results for live hardware and QEMU fixed-point decimal verification.

---

## VI. Discussion

The experimental results confirm that fixed-point base-10 scaling (`SCALE = 10,000`) fits a bare-metal ARMv7 calculator well. Storing every operand and result in the same scaled format eliminated the old division-only limitation, enabled exact decimal input across `+`, `-`, `*`, and `/`, and made chained decimal calculations work without losing fractional digits. Compared with writing a software IEEE-754 floating-point library in ARM assembly, fixed-point arithmetic avoids binary base-2 rounding errors on base-10 decimals (so `0.1 * 0.2` produces exact `0.02` and `1.5 + 2.25` produces exact `3.75`), uses only basic 32-bit integer instructions, and keeps the full compiled image compact at 13,184 bytes.

This design involves two clear trade-offs. First, dedicating four decimal places (`10,000` scale) out of a signed 32-bit integer narrows the maximum representable magnitude from `±2,147,483,647` down to `±214,748.3647`. For typical handheld and classroom calculations, six integer digits plus four decimal digits is ample, and any input or result beyond that bound is trapped cleanly by `ERR: OVERFLOW` rather than silently wrapping around. Second, multiplication and division truncate beyond the fourth fractional digit rather than rounding half-up (for example, `10 / 3 = 3.3333`).

On the hardware side, the two-phase polarity-reversal method reads all four directions from a KY-023 module without an ADC while drawing only 0.66 mA from 3.3 V GPIO pins. Its reliability depends on the symmetry of the two 10 kOhm potentiometers and the internal pull-up resistors holding the resting midpoint near 1.73 V (above the 1.6 V logic-high threshold). On modules with worn or heavily asymmetric potentiometers, resting voltages could drift closer to the undefined region (`0.9 V`-`1.6 V`), in which case an external ADC or discrete button matrix would be preferable. Pairing falling-edge detection with the 150 ms `TIMER` delay eliminated spurious double-steps during live classroom testing.

---

## VII. Future Work

Several extensions can build naturally on the current modular architecture:

1. **64-bit Fixed-Point or Rounding Support:** Extending intermediate accumulators or adding half-up rounding (`+5000` before dividing by `10,000` in `Op_Mul`, and computing a fifth guard digit in `Op_Div`) would improve accuracy on repeating decimals without changing the keypad UI.
2. **Expression Stack and Operator Precedence:** Adding an operator stack in RAM would allow parenthesized multi-operator expressions such as `(1.5 + 2.5) * 3` to follow standard precedence rules.
3. **Memory Registers and Scientific Functions:** Reusing `StateBase` and fixed-point routines makes it straightforward to add `M+`, `M-`, and `MR` memory slots as well as square root (`sqrt`) via Newton-Raphson iteration in fixed-point integer math.
4. **Physical 4x4 Matrix Keypad:** Adding an optional 8-pin GPIO matrix scan module would allow direct one-press key entry alongside the 5-wire KY-023 joystick.

---

## VIII. Conclusion

This project designed, built, and verified a bare-metal ARMv7 mini calculator on a Raspberry Pi 3 Model B V1.2 without an operating system, external libraries, floating-point hardware, or an external ADC chip. By combining the course framebuffer, bitmap font, and System Timer foundations with a 5-wire two-phase polarity-reversal joystick driver and a signed 32-bit fixed-point arithmetic engine (`SCALE = 10,000`), the 13,184-byte `kernel7.img` binary provides a 19-key smartphone-style 640x480 HDMI interface supporting `+`, `-`, `*`, and `/` on both integers and decimal numbers up to four fractional digits.

Live classroom testing on a physical Raspberry Pi 3B and HDMI monitor confirmed stable 4-direction joystick control, flicker-free redrawing, and accurate arithmetic, while automated QEMU `raspi2b` execution verified all 15 fixed-point decimal arithmetic and overflow/divide-by-zero test cases alongside live decimal typing and backspace formatting. All code stays strictly within the basic ARMv7 instruction set taught in class and maps directly back to official Broadcom, ARM, and Raspberry Pi hardware documentation.

---

## References

[1] Raspberry Pi Ltd., *Raspberry Pi 3 Model B Technical Documentation*, https://www.raspberrypi.com/products/raspberry-pi-3-model-b/  
[2] Broadcom Corporation, *BCM2835 ARM Peripherals Datasheet* (Chapter 6: General Purpose I/O, Section 6.1 pp. 89-101; Chapter 12: System Timer p. 172), 2012, https://www.raspberrypi.org/app/uploads/2012/02/BCM2835-ARM-Peripherals.pdf  
[3] ARM Limited, *ARM Architecture Reference Manual ARMv7-A and ARMv7-R edition* (Document ID: DDI 0406; Data Processing Instructions, CPSR NZCV Flags, and MPIDR), https://developer.arm.com/documentation/ddi0406/latest  
[4] Raspberry Pi Firmware Wiki, *Mailbox Property Interface* (Channel 8 Tags and `Set_Palette`), https://github.com/raspberrypi/firmware/wiki/Mailbox-property-interface  
[5] Tomasz Grysztar and Revolution, *FASMARM - Flat Assembler for ARM Documentation (v1.43)*, https://arm.flatassembler.net/  
[6] QEMU Project, *Raspberry Pi Boards (`raspi2b`) System Emulation Documentation*, https://www.qemu.org/docs/master/system/arm/raspi.html  
[7] Swinburne University of Technology, *Computer Systems (COS10004) - Raspberry Pi Labs* (`CHAR4-DIY_KBD`, `DrawPixel-example`, `OK04-Input`, provided in INS316802 course resources), incorporating `Font8x8.asm` and bare-metal framebuffer examples by Peter Lemon (krom), https://github.com/PeterLemon/RaspberryPi  
[8] Raspberry Pi Ltd., *`config.txt` Boot Configuration Documentation*, https://www.raspberrypi.com/documentation/computers/config_txt.html  
[9] D. A. Patterson and J. L. Hennessy, *Computer Organization and Design ARM Edition: The Hardware/Software Interface*, Morgan Kaufmann, 2016, ISBN 978-0-12-801733-3 (RISC Load-Store Architecture, Two's Complement Arithmetic, and Binary Division).

---

## Appendix A. Pin Mapping

**Table 6** provides a quick-reference summary of the five-wire GPIO pinout used on Raspberry Pi 3 Model B.

| Function | Raspberry Pi 3B Pin | BCM GPIO | KY-023 Module Pin |
|---|---|---|---|
| Polarity Drive A (3.3 V / 0 V) | Pin 18 | GPIO24 (Output) | +5V |
| X-Axis Input (Left / Right) | Pin 19 | GPIO10 (Input, Pull-up) | VRx |
| Button Click Input (Select) | Pin 21 | GPIO9 (Input, Pull-up) | SW |
| Polarity Drive B (0 V / 3.3 V) | Pin 22 | GPIO25 (Output) | GND |
| Y-Axis Input (Up / Down) | Pin 23 | GPIO11 (Input, Pull-up) | VRy |

**Table 6.** Pin mapping summary (Appendix A).

---

## Appendix B. StateBase Memory Map and 19-Key Navigation Tables

```
StateBase (14 words = 56 bytes, 4-byte aligned, fixed-point SCALE = 10000):
  +0   ST_VAL_A    ; First signed fixed-point operand (A * 10000)
  +4   ST_VAL_B    ; Second signed fixed-point operand (B * 10000)
  +8   ST_OP       ; Operator code (0=none, 1=+, 2=-, 3=*, 4=/)
  +12  ST_RES      ; Computed signed fixed-point result (Res * 10000)
  +16  ST_ERR      ; Error flag (0=OK, 1=DIV0, 2=OVERFLOW)
  +20  ST_PH       ; Phase (0=input A, 1=input B, 2=result/error)
  +24  ST_HAS_B    ; 1 once operand B has received input
  +28  ST_ONCE     ; 1 after initial full UI paint
  +32  ST_WAS      ; Previous selected key index (0..18)
  +36  ST_PREV     ; Previous GPLEV0 sample (Phase 1)
  +40  ST_SEL      ; Current selected key index (initial = 4, key '7')
  +44  ST_DOT      ; Live decimal mode (0=int, 1=dot pressed, 2..5=1..4 frac digits)
  +48  ST_NEG      ; Active sign flag for operand being edited (0=pos, 1=neg)
  +52  ST_PREV2    ; Previous GPLEV0 sample (Phase 2)

19-Key Layout and 4-Direction Lookup Tables (Src/kernel7.asm):
  Keys:
    db $43, $3C, $4E, $2F   ; Row 0:  0:C   1:<   2:N   3:/
    db $37, $38, $39, $2A   ; Row 1:  4:7   5:8   6:9   7:*
    db $34, $35, $36, $2D   ; Row 2:  8:4   9:5  10:6  11:-
    db $31, $32, $33, $2B   ; Row 3: 12:1  13:2  14:3  15:+
    db $30, $2E, $3D        ; Row 4: 16:0 (cols 0-1) 17:. 18:=

  NavLeft:  [3,0,1,2 | 7,4,5,6 | 11,8,9,10 | 15,12,13,14 | 18,16,17]
  NavRight: [1,2,3,0 | 5,6,7,4 | 9,10,11,8 | 13,14,15,12 | 17,18,16]
  NavUp:    [16,16,17,18 | 0,1,2,3 | 4,5,6,7 | 8,9,10,11 | 12,14,15]
  NavDown:  [4,5,6,7 | 8,9,10,11 | 12,13,14,15 | 16,16,17,18 | 0,2,3]
```

---

## Appendix C. Main Program Structure

The bare-metal firmware in `Src/` compiles from six assembly modules into a single 13,184-byte `kernel7.img`:

- `kernel7.asm`: Boots at `org $8000` with `sp = $1000`, parks secondary CPU cores via `CoreLoop`, initializes the 640x480 8BPP framebuffer and GPIO pins (including internal pull-ups on GPIO9, GPIO10, and GPIO11), runs the two-phase polarity-reversal joystick loop with 150 ms debouncing, manages the 19-key state machine, and draws the keypad.
- `FBinit8.asm`: Sends the Mailbox Property Tag request (Channel 8) to allocate the 640x480 8-bit framebuffer and load the 4-color palette (black, white, dark gray, orange).
- `timer2_2Param.asm`: Unmodified course library providing the `TIMER` microsecond delay routine for HDMI startup settling and 150 ms joystick debouncing.
- `math.asm`: Implements fixed-point (`SCALE = 10,000`) 32-bit signed addition (`Op_Add`), subtraction (`Op_Sub`), 4-term overflow-safe multiplication (`Op_Mul`), binary long division (`UDiv32`), 4-decimal division (`Op_Div`), live decimal digit entry (`Append_Fixed_Digit`), and decimal-aware backspace (`Backspace_Fixed`).
- `display.asm`: Implements `UIntToStr`, dual-mode fixed-point string formatting (`FixedToStr` with live typing preservation and auto-trim result output), `Draw_Str`, and the 2-line 18-character LCD refresh (`Draw_Display`).
- `Font8x8.asm` and `config.txt`: Provide the 8x8 bitmap glyph table (with cleaned rounded `'0'`) and Raspberry Pi 32-bit boot configuration (`arm_64bit=0`, `kernel=kernel7.img`, `disable_overscan=1`).
