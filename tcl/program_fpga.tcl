# ============================================================================
# Vivado Hardware Manager Script
# ============================================================================
# Connects to the local hardware server and programs the target FPGA.
# Target: XC7A35T (EGO1 Board)
# ============================================================================

# 1. Initialize Hardware Manager
open_hw_manager

# 2. Connect to Server
# Allow non-JTAG interfaces if necessary (e.g. Digilent USB)
connect_hw_server -allow_non_jtag

# 3. Detect Target
open_hw_target

# 4. Select Device
# Select the first device in the chain (usually the FPGA itself)
set device [lindex [get_hw_devices] 0]
current_hw_device $device

# 5. Configure Bitstream
# Point to the generated .bit file in the implementation directory
set_property PROGRAM.FILE {vivado_project/matrix_calc_proj.runs/impl_1/matrix_calc_top.bit} $device

# 6. Program Device
puts "Programming device..."
program_hw_devices $device

puts "Programming complete!"

# 7. Cleanup
close_hw_target
disconnect_hw_server
close_hw_manager
