# ============================================================================
# LED Test Programming Script (Tcl)
# ============================================================================

# 1. Connect
open_hw_manager
connect_hw_server -allow_non_jtag
open_hw_target

# 2. Select Device
set device [lindex [get_hw_devices] 0]
current_hw_device $device

# 3. Configure Bitstream (LED Test Version)
set_property PROGRAM.FILE {vivado_led_test/led_test_proj.runs/impl_1/led_test.bit} $device

# 4. Program
puts "Programming LED test..."
program_hw_devices $device
puts "Programming complete!"

# 5. Cleanup
close_hw_target
disconnect_hw_server
close_hw_manager
