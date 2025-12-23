Copyright 1986-2022 Xilinx, Inc. All Rights Reserved. Copyright 2022-2025 Advanced Micro Devices, Inc. All Rights Reserved.
---------------------------------------------------------------------------------------------------------------------------------------------
| Tool Version : Vivado v.2025.1 (win64) Build 6140274 Thu May 22 00:12:29 MDT 2025
| Date         : Tue Dec 23 10:17:18 2025
| Host         : Dell-Inspiron-5518 running 64-bit major release  (build 9200)
| Command      : report_timing_summary -file timing_summary.rst
| Design       : matrix_calc_top
| Device       : 7a35t-csg324
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Routed
---------------------------------------------------------------------------------------------------------------------------------------------

Timing Summary Report

------------------------------------------------------------------------------------------------
| Timer Settings
| --------------
------------------------------------------------------------------------------------------------

  Enable Multi Corner Analysis               :  Yes
  Enable Pessimism Removal                   :  Yes
  Pessimism Removal Resolution               :  Nearest Common Node
  Enable Input Delay Default Clock           :  No
  Enable Preset / Clear Arcs                 :  No
  Disable Flight Delays                      :  No
  Ignore I/O Paths                           :  No
  Timing Early Launch at Borrowing Latches   :  No
  Borrow Time for Max Delay Exceptions       :  Yes
  Merge Timing Exceptions                    :  Yes
  Inter-SLR Compensation                     :  Conservative

  Corner  Analyze    Analyze    
  Name    Max Paths  Min Paths  
  ------  ---------  ---------  
  Slow    Yes        Yes        
  Fast    Yes        Yes        


------------------------------------------------------------------------------------------------
| Report Methodology
| ------------------
------------------------------------------------------------------------------------------------

Rule       Severity  Description                                 Violations  
---------  --------  ------------------------------------------  ----------  
DPIR-1     Warning   Asynchronous driver check                   112         
SYNTH-6    Warning   Timing of a RAM block might be sub-optimal  1           
TIMING-18  Warning   Missing input or output delay               40          

Note: This report is based on the most recent report_methodology run and may not be up-to-date. Run report_methodology on the current design for the latest report.



check_timing report

Table of Contents
-----------------
1. checking no_clock (0)
2. checking constant_clock (0)
3. checking pulse_width_clock (0)
4. checking unconstrained_internal_endpoints (0)
5. checking no_input_delay (10)
6. checking no_output_delay (15)
7. checking multiple_clock (0)
8. checking generated_clocks (0)
9. checking loops (0)
10. checking partial_input_delay (0)
11. checking partial_output_delay (0)
12. checking latch_loops (0)

1. checking no_clock (0)
------------------------
 There are 0 register/latch pins with no clock.


2. checking constant_clock (0)
------------------------------
 There are 0 register/latch pins with constant_clock.


3. checking pulse_width_clock (0)
---------------------------------
 There are 0 register/latch pins which need pulse_width check


4. checking unconstrained_internal_endpoints (0)
------------------------------------------------
 There are 0 pins that are not constrained for maximum delay.

 There are 0 pins that are not constrained for maximum delay due to constant clock.


5. checking no_input_delay (10)
-------------------------------
 There are 10 input ports with no input delay specified. (HIGH)

 There are 0 input ports with no input delay but user has a false path constraint.


6. checking no_output_delay (15)
--------------------------------
 There are 15 ports with no output delay specified. (HIGH)

 There are 0 ports with no output delay but user has a false path constraint

 There are 0 ports with no output delay but with a timing clock defined on it or propagating through it


7. checking multiple_clock (0)
------------------------------
 There are 0 register/latch pins with multiple clocks.


8. checking generated_clocks (0)
--------------------------------
 There are 0 generated clocks that are not connected to a clock source.


9. checking loops (0)
---------------------
 There are 0 combinational loops in the design.


10. checking partial_input_delay (0)
------------------------------------
 There are 0 input ports with partial input delay specified.


11. checking partial_output_delay (0)
-------------------------------------
 There are 0 ports with partial output delay specified.


12. checking latch_loops (0)
----------------------------
 There are 0 combinational latch loops in the design through latch input



------------------------------------------------------------------------------------------------
| Design Timing Summary
| ---------------------
------------------------------------------------------------------------------------------------

    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints  
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------  
      1.295        0.000                      0                 3998        0.019        0.000                      0                 3998       12.000        0.000                       0                  1936  


All user specified timing constraints are met.


------------------------------------------------------------------------------------------------
| Clock Summary
| -------------
------------------------------------------------------------------------------------------------

Clock        Waveform(ns)       Period(ns)      Frequency(MHz)
-----        ------------       ----------      --------------
sys_clk_pin  {0.000 12.500}     25.000          40.000          


------------------------------------------------------------------------------------------------
| Intra Clock Table
| -----------------
------------------------------------------------------------------------------------------------

Clock             WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints  
-----             -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------  
sys_clk_pin         1.295        0.000                      0                 3998        0.019        0.000                      0                 3998       12.000        0.000                       0                  1936  


------------------------------------------------------------------------------------------------
| Inter Clock Table
| -----------------
------------------------------------------------------------------------------------------------

From Clock    To Clock          WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints  
----------    --------          -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------  


------------------------------------------------------------------------------------------------
| Other Path Groups Table
| -----------------------
------------------------------------------------------------------------------------------------

Path Group    From Clock    To Clock          WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints  
----------    ----------    --------          -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------  


------------------------------------------------------------------------------------------------
| Timing Details
| --------------
------------------------------------------------------------------------------------------------


---------------------------------------------------------------------------------------------------
From Clock:  sys_clk_pin
  To Clock:  sys_clk_pin

Setup :            0  Failing Endpoints,  Worst Slack        1.295ns,  Total Violation        0.000ns
Hold  :            0  Failing Endpoints,  Worst Slack        0.019ns,  Total Violation        0.000ns
PW    :            0  Failing Endpoints,  Worst Slack       12.000ns,  Total Violation        0.000ns
---------------------------------------------------------------------------------------------------


Max Delay Paths
--------------------------------------------------------------------------------------
Slack (MET) :             1.295ns  (required time - arrival time)
  Source:                 u_ctrl/cfg_val_min_reg[5]/C
                            (rising edge-triggered cell FDCE clocked by sys_clk_pin  {rise@0.000ns fall@12.500ns period=25.000ns})
  Destination:            u_rgen/mem_wdata_reg[11]/D
                            (rising edge-triggered cell FDCE clocked by sys_clk_pin  {rise@0.000ns fall@12.500ns period=25.000ns})
  Path Group:             sys_clk_pin
  Path Type:              Setup (Max at Slow Process Corner)
  Requirement:            25.000ns  (sys_clk_pin rise@25.000ns - sys_clk_pin rise@0.000ns)
  Data Path Delay:        23.691ns  (logic 13.501ns (56.987%)  route 10.190ns (43.013%))
  Logic Levels:           48  (CARRY4=34 LUT2=1 LUT3=1 LUT4=8 LUT5=1 LUT6=3)
  Clock Path Skew:        -0.040ns (DCD - SCD + CPR)
    Destination Clock Delay (DCD):    4.819ns = ( 29.819 - 25.000 ) 
    Source Clock Delay      (SCD):    5.118ns
    Clock Pessimism Removal (CPR):    0.259ns
  Clock Uncertainty:      0.035ns  ((TSJ^2 + TIJ^2)^1/2 + DJ) / 2 + PE
    Total System Jitter     (TSJ):    0.071ns
    Total Input Jitter      (TIJ):    0.000ns
    Discrete Jitter          (DJ):    0.000ns
    Phase Error              (PE):    0.000ns

    Location             Delay type                Incr(ns)  Path(ns)    Netlist Resource(s)
  -------------------------------------------------------------------    -------------------
                         (clock sys_clk_pin rise edge)
                                                      0.000     0.000 r  
    P17                                               0.000     0.000 r  clk (IN)
                         net (fo=0)                   0.000     0.000    clk
    P17                  IBUF (Prop_ibuf_I_O)         1.478     1.478 r  clk_IBUF_inst/O
                         net (fo=1, routed)           1.972     3.450    clk_IBUF
    BUFGCTRL_X0Y0        BUFG (Prop_bufg_I_O)         0.096     3.546 r  clk_IBUF_BUFG_inst/O
                         net (fo=1936, routed)        1.572     5.118    u_ctrl/clk_IBUF_BUFG
    SLICE_X56Y48         FDCE                                         r  u_ctrl/cfg_val_min_reg[5]/C
  -------------------------------------------------------------------    -------------------
    SLICE_X56Y48         FDCE (Prop_fdce_C_Q)         0.518     5.636 r  u_ctrl/cfg_val_min_reg[5]/Q
                         net (fo=5, routed)           0.868     6.504    u_ctrl/cfg_val_min[5]
    SLICE_X57Y48         LUT4 (Prop_lut4_I3_O)        0.124     6.628 r  u_ctrl/mem_wdata[7]_i_30/O
                         net (fo=1, routed)           0.000     6.628    u_ctrl/mem_wdata[7]_i_30_n_0
    SLICE_X57Y48         CARRY4 (Prop_carry4_S[1]_CO[3])
                                                      0.550     7.178 r  u_ctrl/mem_wdata_reg[7]_i_14/CO[3]
                         net (fo=1, routed)           0.000     7.178    u_ctrl/mem_wdata_reg[7]_i_14_n_0
    SLICE_X57Y49         CARRY4 (Prop_carry4_CI_O[0])
                                                      0.222     7.400 f  u_ctrl/mem_wdata_reg[11]_i_17/O[0]
                         net (fo=14, routed)          0.840     8.240    u_ctrl/u_rgen/range[8]
    SLICE_X55Y50         LUT2 (Prop_lut2_I0_O)        0.299     8.539 r  u_ctrl/mem_wdata[11]_i_38/O
                         net (fo=1, routed)           0.000     8.539    u_ctrl/mem_wdata[11]_i_38_n_0
    SLICE_X55Y50         CARRY4 (Prop_carry4_S[0]_CO[2])
                                                      0.536     9.075 r  u_ctrl/mem_wdata_reg[11]_i_16/CO[2]
                         net (fo=148, routed)         0.788     9.863    u_ctrl/u_rgen/safe_range1
    SLICE_X54Y46         LUT3 (Prop_lut3_I0_O)        0.313    10.176 r  u_ctrl/mem_wdata[11]_i_189/O
                         net (fo=1, routed)           0.000    10.176    u_ctrl/mem_wdata[11]_i_189_n_0
    SLICE_X54Y46         CARRY4 (Prop_carry4_S[0]_CO[3])
                                                      0.513    10.689 r  u_ctrl/mem_wdata_reg[11]_i_156/CO[3]
                         net (fo=1, routed)           0.000    10.689    u_ctrl/mem_wdata_reg[11]_i_156_n_0
    SLICE_X54Y47         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.117    10.806 r  u_ctrl/mem_wdata_reg[11]_i_151/CO[3]
                         net (fo=1, routed)           0.000    10.806    u_ctrl/mem_wdata_reg[11]_i_151_n_0
    SLICE_X54Y48         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.117    10.923 r  u_ctrl/mem_wdata_reg[11]_i_147/CO[3]
                         net (fo=1, routed)           0.000    10.923    u_ctrl/mem_wdata_reg[11]_i_147_n_0
    SLICE_X54Y49         CARRY4 (Prop_carry4_CI_CO[1])
                                                      0.157    11.080 r  u_ctrl/mem_wdata_reg[11]_i_146/CO[1]
                         net (fo=16, routed)          0.775    11.855    u_ctrl/mem_wdata_reg[11]_i_146_n_2
    SLICE_X55Y45         LUT4 (Prop_lut4_I0_O)        0.332    12.187 r  u_ctrl/mem_wdata[11]_i_163/O
                         net (fo=1, routed)           0.000    12.187    u_ctrl/mem_wdata[11]_i_163_n_0
    SLICE_X55Y45         CARRY4 (Prop_carry4_S[1]_CO[3])
                                                      0.550    12.737 r  u_ctrl/mem_wdata_reg[11]_i_138/CO[3]
                         net (fo=1, routed)           0.000    12.737    u_ctrl/mem_wdata_reg[11]_i_138_n_0
    SLICE_X55Y46         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.114    12.851 r  u_ctrl/mem_wdata_reg[11]_i_133/CO[3]
                         net (fo=1, routed)           0.000    12.851    u_ctrl/mem_wdata_reg[11]_i_133_n_0
    SLICE_X55Y47         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.114    12.965 r  u_ctrl/mem_wdata_reg[11]_i_129/CO[3]
                         net (fo=1, routed)           0.000    12.965    u_ctrl/mem_wdata_reg[11]_i_129_n_0
    SLICE_X55Y48         CARRY4 (Prop_carry4_CI_CO[2])
                                                      0.228    13.193 r  u_ctrl/mem_wdata_reg[11]_i_128/CO[2]
                         net (fo=16, routed)          0.687    13.881    u_ctrl/mem_wdata_reg[11]_i_128_n_1
    SLICE_X56Y45         LUT4 (Prop_lut4_I0_O)        0.313    14.194 r  u_ctrl/mem_wdata[11]_i_145/O
                         net (fo=1, routed)           0.000    14.194    u_ctrl/mem_wdata[11]_i_145_n_0
    SLICE_X56Y45         CARRY4 (Prop_carry4_S[1]_CO[3])
                                                      0.533    14.727 r  u_ctrl/mem_wdata_reg[11]_i_120/CO[3]
                         net (fo=1, routed)           0.000    14.727    u_ctrl/mem_wdata_reg[11]_i_120_n_0
    SLICE_X56Y46         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.117    14.844 r  u_ctrl/mem_wdata_reg[11]_i_115/CO[3]
                         net (fo=1, routed)           0.000    14.844    u_ctrl/mem_wdata_reg[11]_i_115_n_0
    SLICE_X56Y47         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.117    14.961 r  u_ctrl/mem_wdata_reg[11]_i_111/CO[3]
                         net (fo=1, routed)           0.000    14.961    u_ctrl/mem_wdata_reg[11]_i_111_n_0
    SLICE_X56Y48         CARRY4 (Prop_carry4_CI_CO[2])
                                                      0.229    15.190 r  u_ctrl/mem_wdata_reg[11]_i_110/CO[2]
                         net (fo=16, routed)          0.759    15.949    u_ctrl/mem_wdata_reg[11]_i_110_n_1
    SLICE_X60Y46         LUT4 (Prop_lut4_I0_O)        0.310    16.259 r  u_ctrl/mem_wdata[11]_i_127/O
                         net (fo=1, routed)           0.000    16.259    u_ctrl/mem_wdata[11]_i_127_n_0
    SLICE_X60Y46         CARRY4 (Prop_carry4_S[1]_CO[3])
                                                      0.533    16.792 r  u_ctrl/mem_wdata_reg[11]_i_102/CO[3]
                         net (fo=1, routed)           0.000    16.792    u_ctrl/mem_wdata_reg[11]_i_102_n_0
    SLICE_X60Y47         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.117    16.909 r  u_ctrl/mem_wdata_reg[11]_i_97/CO[3]
                         net (fo=1, routed)           0.000    16.909    u_ctrl/mem_wdata_reg[11]_i_97_n_0
    SLICE_X60Y48         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.117    17.026 r  u_ctrl/mem_wdata_reg[11]_i_93/CO[3]
                         net (fo=1, routed)           0.000    17.026    u_ctrl/mem_wdata_reg[11]_i_93_n_0
    SLICE_X60Y49         CARRY4 (Prop_carry4_CI_CO[2])
                                                      0.229    17.255 r  u_ctrl/mem_wdata_reg[11]_i_92/CO[2]
                         net (fo=16, routed)          0.664    17.918    u_ctrl/mem_wdata_reg[11]_i_92_n_1
    SLICE_X58Y46         LUT4 (Prop_lut4_I0_O)        0.310    18.228 r  u_ctrl/mem_wdata[11]_i_109/O
                         net (fo=1, routed)           0.000    18.228    u_ctrl/mem_wdata[11]_i_109_n_0
    SLICE_X58Y46         CARRY4 (Prop_carry4_S[1]_CO[3])
                                                      0.550    18.778 r  u_ctrl/mem_wdata_reg[11]_i_83/CO[3]
                         net (fo=1, routed)           0.000    18.778    u_ctrl/mem_wdata_reg[11]_i_83_n_0
    SLICE_X58Y47         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.114    18.892 r  u_ctrl/mem_wdata_reg[11]_i_78/CO[3]
                         net (fo=1, routed)           0.000    18.892    u_ctrl/mem_wdata_reg[11]_i_78_n_0
    SLICE_X58Y48         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.114    19.006 r  u_ctrl/mem_wdata_reg[11]_i_74/CO[3]
                         net (fo=1, routed)           0.000    19.006    u_ctrl/mem_wdata_reg[11]_i_74_n_0
    SLICE_X58Y49         CARRY4 (Prop_carry4_CI_CO[2])
                                                      0.228    19.234 r  u_ctrl/mem_wdata_reg[11]_i_73/CO[2]
                         net (fo=16, routed)          0.801    20.035    u_ctrl/mem_wdata_reg[11]_i_73_n_1
    SLICE_X59Y43         LUT4 (Prop_lut4_I0_O)        0.313    20.348 r  u_ctrl/mem_wdata[11]_i_91/O
                         net (fo=1, routed)           0.000    20.348    u_ctrl/mem_wdata[11]_i_91_n_0
    SLICE_X59Y43         CARRY4 (Prop_carry4_S[1]_CO[3])
                                                      0.550    20.898 r  u_ctrl/mem_wdata_reg[11]_i_60/CO[3]
                         net (fo=1, routed)           0.000    20.898    u_ctrl/mem_wdata_reg[11]_i_60_n_0
    SLICE_X59Y44         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.114    21.012 r  u_ctrl/mem_wdata_reg[11]_i_53/CO[3]
                         net (fo=1, routed)           0.000    21.012    u_ctrl/mem_wdata_reg[11]_i_53_n_0
    SLICE_X59Y45         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.114    21.126 r  u_ctrl/mem_wdata_reg[11]_i_49/CO[3]
                         net (fo=1, routed)           0.000    21.126    u_ctrl/mem_wdata_reg[11]_i_49_n_0
    SLICE_X59Y46         CARRY4 (Prop_carry4_CI_CO[2])
                                                      0.228    21.354 r  u_ctrl/mem_wdata_reg[11]_i_48/CO[2]
                         net (fo=16, routed)          0.655    22.009    u_ctrl/mem_wdata_reg[11]_i_48_n_1
    SLICE_X58Y42         LUT4 (Prop_lut4_I0_O)        0.313    22.322 r  u_ctrl/mem_wdata[7]_i_34/O
                         net (fo=1, routed)           0.000    22.322    u_ctrl/mem_wdata[7]_i_34_n_0
    SLICE_X58Y42         CARRY4 (Prop_carry4_S[1]_CO[3])
                                                      0.550    22.872 r  u_ctrl/mem_wdata_reg[7]_i_19/CO[3]
                         net (fo=1, routed)           0.000    22.872    u_ctrl/mem_wdata_reg[7]_i_19_n_0
    SLICE_X58Y43         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.114    22.986 r  u_ctrl/mem_wdata_reg[11]_i_26/CO[3]
                         net (fo=1, routed)           0.000    22.986    u_ctrl/mem_wdata_reg[11]_i_26_n_0
    SLICE_X58Y44         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.114    23.100 r  u_ctrl/mem_wdata_reg[11]_i_20/CO[3]
                         net (fo=1, routed)           0.000    23.100    u_ctrl/mem_wdata_reg[11]_i_20_n_0
    SLICE_X58Y45         CARRY4 (Prop_carry4_CI_CO[2])
                                                      0.228    23.328 r  u_ctrl/mem_wdata_reg[11]_i_19/CO[2]
                         net (fo=16, routed)          0.741    24.069    u_ctrl/mem_wdata_reg[11]_i_19_n_1
    SLICE_X57Y43         LUT4 (Prop_lut4_I0_O)        0.313    24.382 r  u_ctrl/mem_wdata[3]_i_21/O
                         net (fo=1, routed)           0.000    24.382    u_ctrl/mem_wdata[3]_i_21_n_0
    SLICE_X57Y43         CARRY4 (Prop_carry4_S[1]_CO[3])
                                                      0.550    24.932 r  u_ctrl/mem_wdata_reg[3]_i_8/CO[3]
                         net (fo=1, routed)           0.000    24.932    u_ctrl/mem_wdata_reg[3]_i_8_n_0
    SLICE_X57Y44         CARRY4 (Prop_carry4_CI_O[2])
                                                      0.239    25.171 r  u_ctrl/mem_wdata_reg[7]_i_11/O[2]
                         net (fo=7, routed)           0.656    25.827    u_ctrl/mem_wdata_reg[7]_i_11_n_5
    SLICE_X54Y44         LUT5 (Prop_lut5_I0_O)        0.302    26.129 f  u_ctrl/mem_wdata[11]_i_59/O
                         net (fo=1, routed)           0.615    26.744    u_ctrl/mem_wdata[11]_i_59_n_0
    SLICE_X52Y45         LUT6 (Prop_lut6_I4_O)        0.124    26.868 r  u_ctrl/mem_wdata[11]_i_25/O
                         net (fo=2, routed)           0.853    27.721    u_ctrl/mem_wdata[11]_i_25_n_0
    SLICE_X52Y45         LUT6 (Prop_lut6_I0_O)        0.124    27.845 r  u_ctrl/mem_wdata[11]_i_14/O
                         net (fo=1, routed)           0.488    28.334    u_ctrl/mem_wdata[11]_i_14_n_0
    SLICE_X53Y45         LUT6 (Prop_lut6_I3_O)        0.124    28.458 r  u_ctrl/mem_wdata[11]_i_3/O
                         net (fo=1, routed)           0.000    28.458    u_ctrl/mem_wdata[11]_i_3_n_0
    SLICE_X53Y45         CARRY4 (Prop_carry4_S[2]_O[3])
                                                      0.352    28.810 r  u_ctrl/mem_wdata_reg[11]_i_1/O[3]
                         net (fo=1, routed)           0.000    28.810    u_rgen/D[11]
    SLICE_X53Y45         FDCE                                         r  u_rgen/mem_wdata_reg[11]/D
  -------------------------------------------------------------------    -------------------

                         (clock sys_clk_pin rise edge)
                                                     25.000    25.000 r  
    P17                                               0.000    25.000 r  clk (IN)
                         net (fo=0)                   0.000    25.000    clk
    P17                  IBUF (Prop_ibuf_I_O)         1.408    26.408 r  clk_IBUF_inst/O
                         net (fo=1, routed)           1.868    28.276    clk_IBUF
    BUFGCTRL_X0Y0        BUFG (Prop_bufg_I_O)         0.091    28.367 r  clk_IBUF_BUFG_inst/O
                         net (fo=1936, routed)        1.452    29.819    u_rgen/clk_IBUF_BUFG
    SLICE_X53Y45         FDCE                                         r  u_rgen/mem_wdata_reg[11]/C
                         clock pessimism              0.259    30.078    
                         clock uncertainty           -0.035    30.043    
    SLICE_X53Y45         FDCE (Setup_fdce_C_D)        0.062    30.105    u_rgen/mem_wdata_reg[11]
  -------------------------------------------------------------------
                         required time                         30.105    
                         arrival time                         -28.810    
  -------------------------------------------------------------------
                         slack                                  1.295    





Min Delay Paths
--------------------------------------------------------------------------------------
Slack (MET) :             0.019ns  (arrival time - required time)
  Source:                 u_ctrl/next_val_max_reg[7]/C
                            (rising edge-triggered cell FDRE clocked by sys_clk_pin  {rise@0.000ns fall@12.500ns period=25.000ns})
  Destination:            u_ctrl/cfg_val_max_reg[7]/D
                            (rising edge-triggered cell FDCE clocked by sys_clk_pin  {rise@0.000ns fall@12.500ns period=25.000ns})
  Path Group:             sys_clk_pin
  Path Type:              Hold (Min at Fast Process Corner)
  Requirement:            0.000ns  (sys_clk_pin rise@0.000ns - sys_clk_pin rise@0.000ns)
  Data Path Delay:        0.342ns  (logic 0.164ns (47.964%)  route 0.178ns (52.036%))
  Logic Levels:           0  
  Clock Path Skew:        0.271ns (DCD - SCD - CPR)
    Destination Clock Delay (DCD):    1.989ns
    Source Clock Delay      (SCD):    1.473ns
    Clock Pessimism Removal (CPR):    0.245ns

    Location             Delay type                Incr(ns)  Path(ns)    Netlist Resource(s)
  -------------------------------------------------------------------    -------------------
                         (clock sys_clk_pin rise edge)
                                                      0.000     0.000 r  
    P17                                               0.000     0.000 r  clk (IN)
                         net (fo=0)                   0.000     0.000    clk
    P17                  IBUF (Prop_ibuf_I_O)         0.246     0.246 r  clk_IBUF_inst/O
                         net (fo=1, routed)           0.634     0.880    clk_IBUF
    BUFGCTRL_X0Y0        BUFG (Prop_bufg_I_O)         0.026     0.906 r  clk_IBUF_BUFG_inst/O
                         net (fo=1936, routed)        0.567     1.473    u_ctrl/clk_IBUF_BUFG
    SLICE_X56Y50         FDRE                                         r  u_ctrl/next_val_max_reg[7]/C
  -------------------------------------------------------------------    -------------------
    SLICE_X56Y50         FDRE (Prop_fdre_C_Q)         0.164     1.637 r  u_ctrl/next_val_max_reg[7]/Q
                         net (fo=1, routed)           0.178     1.815    u_ctrl/next_val_max__0[7]
    SLICE_X56Y49         FDCE                                         r  u_ctrl/cfg_val_max_reg[7]/D
  -------------------------------------------------------------------    -------------------

                         (clock sys_clk_pin rise edge)
                                                      0.000     0.000 r  
    P17                                               0.000     0.000 r  clk (IN)
                         net (fo=0)                   0.000     0.000    clk
    P17                  IBUF (Prop_ibuf_I_O)         0.434     0.434 r  clk_IBUF_inst/O
                         net (fo=1, routed)           0.689     1.123    clk_IBUF
    BUFGCTRL_X0Y0        BUFG (Prop_bufg_I_O)         0.029     1.152 r  clk_IBUF_BUFG_inst/O
                         net (fo=1936, routed)        0.838     1.989    u_ctrl/clk_IBUF_BUFG
    SLICE_X56Y49         FDCE                                         r  u_ctrl/cfg_val_max_reg[7]/C
                         clock pessimism             -0.245     1.744    
    SLICE_X56Y49         FDCE (Hold_fdce_C_D)         0.052     1.796    u_ctrl/cfg_val_max_reg[7]
  -------------------------------------------------------------------
                         required time                         -1.796    
                         arrival time                           1.815    
  -------------------------------------------------------------------
                         slack                                  0.019    





Pulse Width Checks
--------------------------------------------------------------------------------------
Clock Name:         sys_clk_pin
Waveform(ns):       { 0.000 12.500 }
Period(ns):         25.000
Sources:            { clk }

Check Type        Corner  Lib Pin             Reference Pin  Required(ns)  Actual(ns)  Slack(ns)  Location      Pin
Min Period        n/a     RAMB18E1/CLKARDCLK  n/a            2.944         25.000      22.056     RAMB18_X2Y16  u_mem/mem_reg/CLKARDCLK
Low Pulse Width   Slow    FDCE/C              n/a            0.500         12.500      12.000     SLICE_X53Y53  btn_prev_reg[0]/C
High Pulse Width  Slow    FDCE/C              n/a            0.500         12.500      12.000     SLICE_X53Y53  btn_prev_reg[0]/C



