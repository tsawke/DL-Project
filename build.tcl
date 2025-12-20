# Vivado Build Script for DL-Project

# Set Part for Ego1 Board (XC7A35T-1CSG324C)
set part "xc7a35tcsg324-1" 

# Create Project
create_project -force matrix_calc_proj ./vivado_project -part $part

# Add Sources
add_files [glob ./rtl/*.v]
add_files -fileset sim_1 [glob ./tb/*.v]
# Add Constraints (if exists)
if {[file exists ./constraints.xdc]} {
    add_files -fileset constrs_1 ./constraints.xdc
}


# Set Top
set_property top matrix_calc_top [current_fileset]
set_property top tb_matrix_calc_top [get_filesets sim_1]

# Run Synthesis
launch_runs synth_1 -jobs 16
wait_on_run synth_1
open_run synth_1

# Report Utilization (Post-Synthesis)
report_utilization -file synthesis_utilization.rst

# Logic to check if we proceed to Implementation (needs constraints usually)
# If no XDC file, implementation might fail or produce random pin mappings which is bad.
# Since we don't have XDC, we can only do Synthesis safely. 
# BUT user asked for bitstream. Bitstream needs pin constraints.
# I will create a placeholder constraint file or ask user.

# For now, I will try to run implementation to see logic utilization.
# Without XDC, "Place Design" works but "Bitstream" generation will error on unconstrained IOs usually 
# unless set strictly to "pullup/down" or similar defaults, but for Board it won't work.

launch_runs impl_1 -jobs 16
wait_on_run impl_1
open_run impl_1

# Report Utilization (Post-Implementation)
report_utilization -file implementation_utilization.rst
report_timing_summary -file timing_summary.rst

# Generate Bitstream
launch_runs impl_1 -to_step write_bitstream
wait_on_run impl_1
