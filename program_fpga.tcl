# Vivado TCL Script to Program FPGA
# For Ego1 Board (XC7A35T-1CSG324C)

# Open Hardware Manager
open_hw_manager

# Connect to hardware server
connect_hw_server -allow_non_jtag

# Open target (auto-detect)
open_hw_target

# Get the first device
set device [lindex [get_hw_devices] 0]
current_hw_device $device

# Set the bitstream file
set_property PROGRAM.FILE {vivado_project/matrix_calc_proj.runs/impl_1/matrix_calc_top.bit} $device

# Program the device
puts "Programming device..."
program_hw_devices $device

puts "Programming complete!"

# Close connection
close_hw_target
disconnect_hw_server
close_hw_manager
