# ============================================================================
# Vivado Build Script for DL-Project (Optimized)
# ============================================================================
# Automates project creation, synthesis, and implementation.
# Target Board: EGO1 (Artix-7 XC7A35T-1CSG324C)
# ============================================================================

# 0. Performance Settings
set_param general.maxThreads 8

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

# 4. Synthesis Optimization
# Use faster synthesis strategy
set_property strategy Flow_PerfOptimized_high [get_runs synth_1]
# Enable incremental synthesis if checkpoint exists
if {[file exists ./vivado_project/matrix_calc_proj.runs/synth_1/matrix_calc_top.dcp]} {
    set_property AUTO_INCREMENTAL_CHECKPOINT 1 [get_runs synth_1]
}

# Run synthesis (multithreaded - use actual CPU cores)
launch_runs synth_1 -jobs 4
wait_on_run synth_1
open_run synth_1

# Generate Post-Synthesis Reports
report_utilization -file synthesis_utilization.rst

# 5. Implementation Optimization
# Use faster implementation strategy
set_property strategy Performance_Explore [get_runs impl_1]
# Enable incremental implementation if checkpoint exists
if {[file exists ./vivado_project/matrix_calc_proj.runs/impl_1/matrix_calc_top_routed.dcp]} {
    set_property AUTO_INCREMENTAL_CHECKPOINT 1 [get_runs impl_1]
}

# Place and Route the design (including bitstream in one run)
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
open_run impl_1

# Generate Post-Implementation Reports
report_utilization -file implementation_utilization.rst
report_timing_summary -file timing_summary.rst

