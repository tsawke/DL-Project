# Program LED Test to FPGA
open_hw_manager
connect_hw_server -allow_non_jtag
open_hw_target
set device [lindex [get_hw_devices] 0]
current_hw_device $device
set_property PROGRAM.FILE {vivado_led_test/led_test_proj.runs/impl_1/led_test.bit} $device
puts "Programming LED test..."
program_hw_devices $device
puts "Programming complete!"
close_hw_target
disconnect_hw_server
close_hw_manager
