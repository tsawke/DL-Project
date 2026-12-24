# ============================================================================
# Vivado Build Script for Simple Demo Module
# ============================================================================
# Target Board: EGO1 (Artix-7 XC7A35T-1CSG324C)
# Top Module: simple_demo
# ============================================================================

# 0. Performance Settings
set_param general.maxThreads 8

# 1. Target Definition
set part "xc7a35tcsg324-1" 

# 2. Project Initialization
create_project -force simple_demo_proj ./vivado_demo -part $part

# 3. Source Management
# Add only the demo module
add_files ./rtl/simple_demo.v
# Add Constraints
if {[file exists ./constraints.xdc]} {
    add_files -fileset constrs_1 ./constraints.xdc
}

# Set Top-Level Module
set_property top simple_demo [current_fileset]

# 4. Synthesis
set_property strategy Flow_PerfOptimized_high [get_runs synth_1]
launch_runs synth_1 -jobs 4
wait_on_run synth_1
open_run synth_1

# Generate Post-Synthesis Reports
report_utilization -file demo_synthesis_utilization.rst

# 5. Implementation + Bitstream
set_property strategy Performance_Explore [get_runs impl_1]
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
open_run impl_1

# Generate Post-Implementation Reports
report_utilization -file demo_implementation_utilization.rst
report_timing_summary -file demo_timing_summary.rst

puts "=========================================="
puts "  Demo Bitstream Generated Successfully!"
puts "=========================================="
