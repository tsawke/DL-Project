# ============================================================================
# Vivado Simulation Script (GUI Mode)
# ============================================================================
# Sets up an in-memory project for behavioral simulation.
# Launches the Waveform Viewer.
# ============================================================================

# 1. Project Initialization
# Create a temporary project in ./vivado_sim_setup
# Using Artix-7 part as default for simulation context
create_project -force sim_main_proj ./vivado_sim_setup -part xc7a35tcpg236-1

# 2. Source Management
# Add all RTL and Testbench files
add_files [glob ./rtl/*.v]
add_files -fileset sim_1 [glob ./tb/*.v]

# 3. Hierarchy Configuration
# Set the testbench as the top module
set_property top tb_matrix_calc_top [get_filesets sim_1]

# 4. Launch Simulation
# Open the Vivado Simulator with the 'sim_1' fileset
launch_simulation -mode behavioral -simset sim_1

# 5. Execution
# Run the simulation indefinitely (user controls via GUI buttons)
run all
