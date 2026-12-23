Op_Add:
  adds r0, r0, r1
  bvs add_ovfl
  cmp r0, #$80000000
  beq add_ovfl
  mov r1, #0
  bx lr
add_ovfl:
  mov r0, #0
  mov r1, #2
  bx lr

Op_Sub:
  subs r0, r0, r1
  bvs sub_ovfl
  cmp r0, #$80000000
  beq sub_ovfl
  mov r1, #0
  bx lr
sub_ovfl:
  mov r0, #0
  mov r1, #2
  bx lr

Op_Mul:
  push {r2-r9, lr}
  cmp r0, #0
  beq mul_zero
  cmp r1, #0
  beq mul_zero

  eor r9, r0, r1
  cmp r0, #0
  bge mul_a_pos
  mov r2, #0
  sub r0, r2, r0
mul_a_pos:
  cmp r1, #0
  bge mul_b_pos
  mov r2, #0
  sub r1, r2, r1
mul_b_pos:
  mov r6, r1

  mov r1, #$2700
  orr r1, r1, #$10
  bl UDiv32
  mov r4, r0
  mov r5, r1

  mov r0, r6
  mov r1, #$2700
  orr r1, r1, #$10
  bl UDiv32
  mov r6, r0
  mov r7, r1

  mul r0, r5, r7
  mov r1, #$2700
  orr r1, r1, #$10
  bl UDiv32
  mov r8, r0

  mul r0, r4, r7
  adds r8, r8, r0
  bvs mul_ovfl

  mul r0, r6, r5
  adds r8, r8, r0
  bvs mul_ovfl

  cmp r4, #0
  beq mul_apply_sign
  cmp r6, #0
  beq mul_apply_sign
  mov r0, #$030000
  orr r0, r0, #$4600
  orr r0, r0, #$DC
  mov r1, r6
  bl UDiv32
  cmp r4, r0
  bhi mul_ovfl
  mul r0, r4, r6
  mov r1, #$2700
  orr r1, r1, #$10
  mul r0, r0, r1
  adds r8, r8, r0
  bvs mul_ovfl

mul_apply_sign:
  mov r0, r8
  cmp r0, #0
  beq mul_ok
  tst r9, #$80000000
  beq mul_ok
  mov r1, #0
  sub r0, r1, r0
mul_ok:
  mov r1, #0
  pop {r2-r9, lr}
  bx lr
mul_zero:
  mov r0, #0
  mov r1, #0
  pop {r2-r9, lr}
  bx lr
mul_ovfl:
  mov r0, #0
  mov r1, #2
  pop {r2-r9, lr}
  bx lr

UDiv32:
  push {r2-r4, lr}
  mov r2, #0
  mov r3, #1
  mov r4, r1
udiv_shift:
  cmp r4, r0
  bcs udiv_div
  tst r4, #$80000000
  bne udiv_div
  lsl r4, #1
  lsl r3, #1
  b udiv_shift
udiv_div:
  cmp r0, r4
  bcc udiv_next
  sub r0, r0, r4
  add r2, r2, r3
udiv_next:
  lsr r4, #1
  lsr r3, #1
  cmp r3, #0
  bne udiv_div
  mov r1, r0
  mov r0, r2
  pop {r2-r4, lr}
  bx lr

Op_Div:
  push {r2-r8, lr}
  cmp r1, #0
  beq opdiv_zero

  eor r4, r0, r1
  cmp r0, #0
  bge opdiv_a_pos
  mov r2, #0
  sub r0, r2, r0
opdiv_a_pos:
  cmp r1, #0
  bge opdiv_b_pos
  mov r2, #0
  sub r1, r2, r1
opdiv_b_pos:
  mov r5, r1
  bl UDiv32
  mov r6, r0
  mov r7, r1

  mov r2, #$030000
  orr r2, r2, #$4600
  orr r2, r2, #$DC
  cmp r6, r2
  bhi opdiv_ovfl

  mov r8, #0
  cmp r7, #0
  beq opdiv_combine
  cmp r5, #$10000000
  bcc opdiv_frac_start
  lsr r7, #4
  lsr r5, #4
opdiv_frac_start:
  mov r2, #4
opdiv_frac_loop:
  mov r3, #10
  mul r0, r7, r3
  mov r1, r5
  bl UDiv32
  mov r7, r1
  mov r3, #10
  mul r8, r8, r3
  add r8, r8, r0
  subs r2, r2, #1
  bne opdiv_frac_loop

opdiv_combine:
  mov r2, #$2700
  orr r2, r2, #$10
  mul r0, r6, r2
  adds r0, r0, r8
  bvs opdiv_ovfl

  cmp r0, #0
  beq opdiv_ok
  tst r4, #$80000000
  beq opdiv_ok
  mov r2, #0
  sub r0, r2, r0
opdiv_ok:
  mov r1, #0
  pop {r2-r8, lr}
  bx lr
opdiv_zero:
  mov r0, #0
  mov r1, #1
  pop {r2-r8, lr}
  bx lr
opdiv_ovfl:
  mov r0, #0
  mov r1, #2
  pop {r2-r8, lr}
  bx lr

Append_Fixed_Digit:
  push {r4-r7, lr}
  mov r4, r0
  mov r5, r1
  mov r6, r2
  mov r7, r3

  cmp r0, #0
  bge afd_abs_ok
  mov r1, #0
  sub r0, r1, r0
afd_abs_ok:
  cmp r6, #0
  bne afd_frac

  mov r1, #$2700
  orr r1, r1, #$10
  bl UDiv32
  mov r1, #$5300
  orr r1, r1, #$E2
  cmp r0, r1
  bhi afd_fail
  bne afd_int_ok
  cmp r5, #8
  bhi afd_fail
afd_int_ok:
  mov r1, #10
  mul r0, r0, r1
  add r0, r0, r5
  mov r1, #$2700
  orr r1, r1, #$10
  mul r0, r0, r1
  mov r2, #0
  b afd_apply_sign

afd_frac:
  cmp r6, #5
  bcs afd_fail
  mov r1, #1000
  cmp r6, #1
  beq afd_weight_ok
  mov r1, #100
  cmp r6, #2
  beq afd_weight_ok
  mov r1, #10
  cmp r6, #3
  beq afd_weight_ok
  mov r1, #1
afd_weight_ok:
  mul r1, r5, r1
  adds r0, r0, r1
  bvs afd_fail
  add r2, r6, #1

afd_apply_sign:
  cmp r7, #0
  beq afd_ok
  cmp r0, #0
  beq afd_ok
  mov r1, #0
  sub r0, r1, r0
afd_ok:
  mov r1, #0
  pop {r4-r7, lr}
  bx lr
afd_fail:
  mov r0, r4
  mov r1, #2
  mov r2, r6
  pop {r4-r7, lr}
  bx lr

Backspace_Fixed:
  push {r1, r4-r6, lr}
  mov r4, r2
  mov r5, r3

  cmp r0, #0
  bge bsf_abs_ok
  mov r1, #0
  sub r0, r1, r0
bsf_abs_ok:
  cmp r4, #0
  beq bsf_int
  cmp r4, #1
  bne bsf_frac_digit
  mov r4, #0
  b bsf_apply_sign

bsf_frac_digit:
  mov r6, #$2700
  orr r6, r6, #$10
  cmp r4, #2
  beq bsf_step_ok
  mov r6, #1000
  cmp r4, #3
  beq bsf_step_ok
  mov r6, #100
  cmp r4, #4
  beq bsf_step_ok
  mov r6, #10
bsf_step_ok:
  mov r1, r6
  bl UDiv32
  mul r0, r0, r6
  sub r4, r4, #1
  b bsf_apply_sign

bsf_int:
  mov r1, #$2700
  orr r1, r1, #$10
  bl UDiv32
  mov r1, #10
  bl UDiv32
  mov r1, #$2700
  orr r1, r1, #$10
  mul r0, r0, r1
  cmp r0, #0
  bne bsf_apply_sign
  mov r5, #0

bsf_apply_sign:
  cmp r5, #0
  beq bsf_done
  cmp r0, #0
  beq bsf_done
  mov r1, #0
  sub r0, r1, r0
bsf_done:
  mov r2, r4
  mov r3, r5
  pop {r1, r4-r6, lr}
  bx lr
