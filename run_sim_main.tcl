# Vivado Tcl Script for Main Simulation
# Sets up the project in memory and launches simulation GUI

# 1. Create Project (In-memory / Non-project mode)
# Use a temp directory for simulation outputs
create_project -force sim_main_proj ./vivado_sim_setup -part xc7a35tcpg236-1

# 2. Add Sources
add_files [glob ./rtl/*.v]
add_files -fileset sim_1 [glob ./tb/*.v]

# 3. Set Top Level
set_property top tb_matrix_calc_top [get_filesets sim_1]

# 4. Launch Simulation
# This opens the Waveform Viewer
launch_simulation -mode behavioral -simset sim_1

# 5. Run for a bit (Optional, user can press Play in GUI)
# 5. Run until $finish
run all
