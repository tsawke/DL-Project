# ============================================================================
# Vivado Build Script for DL-Project
# ============================================================================
# Automates project creation, synthesis, and implementation.
# Target Board: EGO1 (Artix-7 XC7A35T-1CSG324C)
# ============================================================================

# 1. Target Definition
set part "xc7a35tcsg324-1" 

# 2. Project Initialization
# Create a new project in ./vivado_project, overwriting if exists
create_project -force matrix_calc_proj ./vivado_project -part $part

# 3. Source Management
# Add all RTL files
add_files [glob ./rtl/*.v]
# Add Simulation files (for project completeness, though not used in bitstream)
add_files -fileset sim_1 [glob ./tb/*.v]
# Add Constraints
if {[file exists ./constraints.xdc]} {
    add_files -fileset constrs_1 ./constraints.xdc
}

# Set Top-Level Modules
set_property top matrix_calc_top [current_fileset]
set_property top tb_matrix_calc_top [get_filesets sim_1]

# 4. Synthesis
# Run synthesis (multithreaded)
launch_runs synth_1 -jobs 16
wait_on_run synth_1
open_run synth_1

# Generate Post-Synthesis Reports
report_utilization -file synthesis_utilization.rst

# 5. Implementation
# Place and Route the design
launch_runs impl_1 -jobs 16
wait_on_run impl_1
open_run impl_1

# Generate Post-Implementation Reports
report_utilization -file implementation_utilization.rst
report_timing_summary -file timing_summary.rst

# 6. Bitstream Generation
# Create the .bit file for programming
launch_runs impl_1 -to_step write_bitstream
wait_on_run impl_1
