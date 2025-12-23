# ============================================================================
# Vivado Build Script for LED Test
# ============================================================================
# Minimal build script for the 'led_test.v' health check design.
# ============================================================================

# 1. Target Definition
set part "xc7a35tcsg324-1"

# 2. Project Initialization
create_project -force led_test_proj ./vivado_led_test -part $part

# 3. Source Management
add_files ./rtl/led_test.v
# Reuse the main constraints file (pin mappings are shared)
add_files -fileset constrs_1 ./constraints.xdc

# Set Top Module
set_property top led_test [current_fileset]

# 4. Synthesis
launch_runs synth_1 -jobs 4
wait_on_run synth_1

# 5. Implementation
launch_runs impl_1 -jobs 4
wait_on_run impl_1

# 6. Bitstream Generation
launch_runs impl_1 -to_step write_bitstream
wait_on_run impl_1

puts "LED Test Build Complete!"
puts "Bitstream: vivado_led_test/led_test_proj.runs/impl_1/led_test.bit"
