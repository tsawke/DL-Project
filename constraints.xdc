# Clock signal (Example for 100MHz)
# set_property PACKAGE_PIN W5 [get_ports clk]
# set_property IOSTANDARD LVCMOS33 [get_ports clk]
# create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports clk]

# Reset (Active Low)
# set_property PACKAGE_PIN U18 [get_ports rst_n]
# set_property IOSTANDARD LVCMOS33 [get_ports rst_n]

# UART
# set_property PACKAGE_PIN B18 [get_ports uart_rx_in]
# set_property IOSTANDARD LVCMOS33 [get_ports uart_rx_in]
# set_property PACKAGE_PIN A18 [get_ports uart_tx_out]
# set_property IOSTANDARD LVCMOS33 [get_ports uart_tx_out]

# Switches
# set_property PACKAGE_PIN V17 [get_ports {sw[0]}]
# set_property IOSTANDARD LVCMOS33 [get_ports {sw[0]}]
# ...

# LEDs
# set_property PACKAGE_PIN U16 [get_ports {led[0]}]
# set_property IOSTANDARD LVCMOS33 [get_ports {led[0]}]
# ...
