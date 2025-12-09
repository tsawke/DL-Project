# Vivado Tcl Script for Running Simulation
# 运行仿真的 Vivado Tcl 脚本

# 1. Create Project in memory (non-project mode efficient for batch)
# 1. 在内存中创建项目（非项目模式适合批处理脚本）
create_project -force -part xc7a35tcpg236-1 sim_test_proj ./vivado_sim_proj

# 2. Add Source Files
# 2. 添加源文件
add_files ./rtl/simple_adder.v
add_files -fileset sim_1 ./tb/tb_simple_adder.v

# 3. Set Top Level
# 3. 设置顶层模块
set_property top tb_simple_adder [get_filesets sim_1]

# 4. Launch Simulation
# 4. 启动仿真
# -mode behavioral : Behavioral Simulation (行为级仿真)
launch_simulation -mode behavioral -simset sim_1

# 5. Run signals (Optional in batch, usually auto-runs in GUI)
# 5. 运行信号（批处理中可选，GUI中通常自动运行）
# run all
