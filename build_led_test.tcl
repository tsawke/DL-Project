# Vivado Build Script for LED Test
# For Ego1 Board (XC7A35T-1CSG324C)

set part "xc7a35tcsg324-1"

# Create Project
create_project -force led_test_proj ./vivado_led_test -part $part

# Add Test Source
add_files ./rtl/led_test.v

# Add Constraints
add_files -fileset constrs_1 ./constraints.xdc

# Set Top
set_property top led_test [current_fileset]

# Run Synthesis
launch_runs synth_1 -jobs 4
wait_on_run synth_1

# Run Implementation
launch_runs impl_1 -jobs 4
wait_on_run impl_1

# Generate Bitstream
launch_runs impl_1 -to_step write_bitstream
wait_on_run impl_1

puts "LED Test Build Complete!"
puts "Bitstream: vivado_led_test/led_test_proj.runs/impl_1/led_test.bit"
