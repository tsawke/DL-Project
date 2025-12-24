# ============================================================================
# Vivado Hardware Manager Launcher
# ============================================================================
# Opens the Hardware Manager GUI for manual debugging or programming.
# ============================================================================

# Open Hardware Manager panel
open_hw_manager

# Try to connect to hardware server
catch {
    connect_hw_server -allow_non_jtag
    open_hw_target
}

# Print instructions
puts ""
puts "=============================================="
puts "  Vivado Hardware Manager Ready"
puts "=============================================="
puts ""
puts "To program FPGA:"
puts "  1. Right-click device -> Program Device"
puts "  2. Browse to: vivado_project/matrix_calc_proj.runs/impl_1/matrix_calc_top.bit"
puts ""
puts "For Serial Terminal:"
puts "  - Use external tool: PuTTY, Tera Term, or Serial Debug Tool"
puts "  - COM port settings: 115200, 8N1"
puts ""
puts "=============================================="
