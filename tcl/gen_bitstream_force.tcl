# ============================================================================
# Bitstream Generator (Force Mode)
# ============================================================================
# Forces the write_bitstream command on a routed checkpoint.
# Use if Vivado GUI fails to generate a bit file after implementation.
# ============================================================================

open_checkpoint vivado_project/matrix_calc_proj.runs/impl_1/matrix_calc_top_routed.dcp
write_bitstream -force matrix_calc_top.bit
exit
