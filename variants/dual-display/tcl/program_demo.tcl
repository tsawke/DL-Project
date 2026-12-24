# ============================================================================
# Program Simple Demo Bitstream to FPGA
# ============================================================================
# Target: XC7A35T (EGO1 Board)
# Bitstream: vivado_demo/simple_demo_proj.runs/impl_1/simple_demo.bit
# ============================================================================

# 1. Initialize Hardware Manager
open_hw_manager

# 2. Connect to Server
connect_hw_server -allow_non_jtag

# 3. Detect Target
open_hw_target

# 4. Select Device
set device [lindex [get_hw_devices] 0]
current_hw_device $device

# 5. Configure Bitstream
set_property PROGRAM.FILE {vivado_demo/simple_demo_proj.runs/impl_1/simple_demo.bit} $device

# 6. Program Device
puts "Programming demo bitstream..."
program_hw_devices $device

puts "Programming complete!"

# 7. Cleanup
close_hw_target
disconnect_hw_server
close_hw_manager
