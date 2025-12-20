Copyright 1986-2022 Xilinx, Inc. All Rights Reserved. Copyright 2022-2025 Advanced Micro Devices, Inc. All Rights Reserved.
---------------------------------------------------------------------------------------------------------------------------------------------
| Tool Version : Vivado v.2025.1 (win64) Build 6140274 Thu May 22 00:12:29 MDT 2025
| Date         : Sun Dec 21 04:28:47 2025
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
DPIR-1     Warning   Asynchronous driver check                   126         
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
5. checking no_input_delay (6)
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


5. checking no_input_delay (6)
------------------------------
 There are 6 input ports with no input delay specified. (HIGH)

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
      0.345        0.000                      0                 3086        0.059        0.000                      0                 3086        5.055        0.000                       0                  1447  


All user specified timing constraints are met.


------------------------------------------------------------------------------------------------
| Clock Summary
| -------------
------------------------------------------------------------------------------------------------

Clock        Waveform(ns)       Period(ns)      Frequency(MHz)
-----        ------------       ----------      --------------
sys_clk_pin  {0.000 5.555}      11.110          90.009          


------------------------------------------------------------------------------------------------
| Intra Clock Table
| -----------------
------------------------------------------------------------------------------------------------

Clock             WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints  
-----             -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------  
sys_clk_pin         0.345        0.000                      0                 3086        0.059        0.000                      0                 3086        5.055        0.000                       0                  1447  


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

Setup :            0  Failing Endpoints,  Worst Slack        0.345ns,  Total Violation        0.000ns
Hold  :            0  Failing Endpoints,  Worst Slack        0.059ns,  Total Violation        0.000ns
PW    :            0  Failing Endpoints,  Worst Slack        5.055ns,  Total Violation        0.000ns
---------------------------------------------------------------------------------------------------


Max Delay Paths
--------------------------------------------------------------------------------------
Slack (MET) :             0.345ns  (required time - arrival time)
  Source:                 u_conv/kr_reg[0]/C
                            (rising edge-triggered cell FDCE clocked by sys_clk_pin  {rise@0.000ns fall@5.555ns period=11.110ns})
  Destination:            u_conv/acc_reg[11]/D
                            (rising edge-triggered cell FDCE clocked by sys_clk_pin  {rise@0.000ns fall@5.555ns period=11.110ns})
  Path Group:             sys_clk_pin
  Path Type:              Setup (Max at Slow Process Corner)
  Requirement:            11.110ns  (sys_clk_pin rise@11.110ns - sys_clk_pin rise@0.000ns)
  Data Path Delay:        10.723ns  (logic 6.045ns (56.373%)  route 4.678ns (43.627%))
  Logic Levels:           9  (CARRY4=3 DSP48E1=1 LUT2=2 LUT3=1 LUT6=2)
  Clock Path Skew:        -0.038ns (DCD - SCD + CPR)
    Destination Clock Delay (DCD):    4.804ns = ( 15.914 - 11.110 ) 
    Source Clock Delay      (SCD):    5.101ns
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
                         net (fo=1447, routed)        1.555     5.101    u_conv/clk_IBUF_BUFG
    SLICE_X15Y21         FDCE                                         r  u_conv/kr_reg[0]/C
  -------------------------------------------------------------------    -------------------
    SLICE_X15Y21         FDCE (Prop_fdce_C_Q)         0.456     5.557 r  u_conv/kr_reg[0]/Q
                         net (fo=29, routed)          1.216     6.773    u_conv/kr[0]
    SLICE_X12Y23         LUT3 (Prop_lut3_I0_O)        0.124     6.897 r  u_conv/acc1_i_49/O
                         net (fo=12, routed)          0.807     7.704    u_conv/acc1_i_49_n_0
    SLICE_X14Y25         LUT6 (Prop_lut6_I4_O)        0.124     7.828 r  u_conv/acc1_i_20/O
                         net (fo=1, routed)           0.654     8.482    u_conv/acc1_i_20_n_0
    SLICE_X12Y25         LUT6 (Prop_lut6_I4_O)        0.124     8.606 r  u_conv/acc1_i_5/O
                         net (fo=6, routed)           0.760     9.365    u_conv/acc1_i_5_n_0
    DSP48_X0Y8           DSP48E1 (Prop_dsp48e1_A[15]_P[0])
                                                      3.841    13.206 r  u_conv/acc1/P[0]
                         net (fo=1, routed)           0.617    13.823    u_conv/acc1_n_105
    SLICE_X10Y20         LUT2 (Prop_lut2_I1_O)        0.124    13.947 r  u_conv/acc[3]_i_6/O
                         net (fo=1, routed)           0.000    13.947    u_conv/acc[3]_i_6_n_0
    SLICE_X10Y20         CARRY4 (Prop_carry4_S[0]_CO[3])
                                                      0.513    14.460 r  u_conv/acc_reg[3]_i_2/CO[3]
                         net (fo=1, routed)           0.000    14.460    u_conv/acc_reg[3]_i_2_n_0
    SLICE_X10Y21         CARRY4 (Prop_carry4_CI_CO[3])
                                                      0.117    14.577 r  u_conv/acc_reg[7]_i_2/CO[3]
                         net (fo=1, routed)           0.000    14.577    u_conv/acc_reg[7]_i_2_n_0
    SLICE_X10Y22         CARRY4 (Prop_carry4_CI_O[3])
                                                      0.315    14.892 r  u_conv/acc_reg[11]_i_3/O[3]
                         net (fo=1, routed)           0.626    15.518    u_conv/acc0[11]
    SLICE_X11Y22         LUT2 (Prop_lut2_I0_O)        0.307    15.825 r  u_conv/acc[11]_i_2/O
                         net (fo=1, routed)           0.000    15.825    u_conv/acc[11]_i_2_n_0
    SLICE_X11Y22         FDCE                                         r  u_conv/acc_reg[11]/D
  -------------------------------------------------------------------    -------------------

                         (clock sys_clk_pin rise edge)
                                                     11.110    11.110 r  
    P17                                               0.000    11.110 r  clk (IN)
                         net (fo=0)                   0.000    11.110    clk
    P17                  IBUF (Prop_ibuf_I_O)         1.408    12.518 r  clk_IBUF_inst/O
                         net (fo=1, routed)           1.868    14.386    clk_IBUF
    BUFGCTRL_X0Y0        BUFG (Prop_bufg_I_O)         0.091    14.477 r  clk_IBUF_BUFG_inst/O
                         net (fo=1447, routed)        1.437    15.914    u_conv/clk_IBUF_BUFG
    SLICE_X11Y22         FDCE                                         r  u_conv/acc_reg[11]/C
                         clock pessimism              0.259    16.173    
                         clock uncertainty           -0.035    16.138    
    SLICE_X11Y22         FDCE (Setup_fdce_C_D)        0.032    16.170    u_conv/acc_reg[11]
  -------------------------------------------------------------------
                         required time                         16.170    
                         arrival time                         -15.825    
  -------------------------------------------------------------------
                         slack                                  0.345    





Min Delay Paths
--------------------------------------------------------------------------------------
Slack (MET) :             0.059ns  (arrival time - required time)
  Source:                 u_tx/tx_busy_reg/C
                            (rising edge-triggered cell FDCE clocked by sys_clk_pin  {rise@0.000ns fall@5.555ns period=11.110ns})
  Destination:            u_disp/state_reg[0]/D
                            (rising edge-triggered cell FDCE clocked by sys_clk_pin  {rise@0.000ns fall@5.555ns period=11.110ns})
  Path Group:             sys_clk_pin
  Path Type:              Hold (Min at Fast Process Corner)
  Requirement:            0.000ns  (sys_clk_pin rise@0.000ns - sys_clk_pin rise@0.000ns)
  Data Path Delay:        0.416ns  (logic 0.231ns (55.532%)  route 0.185ns (44.468%))
  Logic Levels:           2  (LUT6=2)
  Clock Path Skew:        0.265ns (DCD - SCD - CPR)
    Destination Clock Delay (DCD):    1.981ns
    Source Clock Delay      (SCD):    1.466ns
    Clock Pessimism Removal (CPR):    0.250ns

    Location             Delay type                Incr(ns)  Path(ns)    Netlist Resource(s)
  -------------------------------------------------------------------    -------------------
                         (clock sys_clk_pin rise edge)
                                                      0.000     0.000 r  
    P17                                               0.000     0.000 r  clk (IN)
                         net (fo=0)                   0.000     0.000    clk
    P17                  IBUF (Prop_ibuf_I_O)         0.246     0.246 r  clk_IBUF_inst/O
                         net (fo=1, routed)           0.634     0.880    clk_IBUF
    BUFGCTRL_X0Y0        BUFG (Prop_bufg_I_O)         0.026     0.906 r  clk_IBUF_BUFG_inst/O
                         net (fo=1447, routed)        0.560     1.466    u_tx/clk_IBUF_BUFG
    SLICE_X35Y55         FDCE                                         r  u_tx/tx_busy_reg/C
  -------------------------------------------------------------------    -------------------
    SLICE_X35Y55         FDCE (Prop_fdce_C_Q)         0.141     1.607 f  u_tx/tx_busy_reg/Q
                         net (fo=4, routed)           0.122     1.729    u_disp/tx_busy
    SLICE_X37Y55         LUT6 (Prop_lut6_I4_O)        0.045     1.774 r  u_disp/state[2]_i_3/O
                         net (fo=3, routed)           0.063     1.837    u_disp/state
    SLICE_X37Y55         LUT6 (Prop_lut6_I4_O)        0.045     1.882 r  u_disp/state[0]_i_1/O
                         net (fo=1, routed)           0.000     1.882    u_disp/state[0]_i_1_n_0
    SLICE_X37Y55         FDCE                                         r  u_disp/state_reg[0]/D
  -------------------------------------------------------------------    -------------------

                         (clock sys_clk_pin rise edge)
                                                      0.000     0.000 r  
    P17                                               0.000     0.000 r  clk (IN)
                         net (fo=0)                   0.000     0.000    clk
    P17                  IBUF (Prop_ibuf_I_O)         0.434     0.434 r  clk_IBUF_inst/O
                         net (fo=1, routed)           0.689     1.123    clk_IBUF
    BUFGCTRL_X0Y0        BUFG (Prop_bufg_I_O)         0.029     1.152 r  clk_IBUF_BUFG_inst/O
                         net (fo=1447, routed)        0.829     1.981    u_disp/clk_IBUF_BUFG
    SLICE_X37Y55         FDCE                                         r  u_disp/state_reg[0]/C
                         clock pessimism             -0.250     1.731    
    SLICE_X37Y55         FDCE (Hold_fdce_C_D)         0.092     1.823    u_disp/state_reg[0]
  -------------------------------------------------------------------
                         required time                         -1.823    
                         arrival time                           1.882    
  -------------------------------------------------------------------
                         slack                                  0.059    





Pulse Width Checks
--------------------------------------------------------------------------------------
Clock Name:         sys_clk_pin
Waveform(ns):       { 0.000 5.555 }
Period(ns):         11.110
Sources:            { clk }

Check Type        Corner  Lib Pin             Reference Pin  Required(ns)  Actual(ns)  Slack(ns)  Location      Pin
Min Period        n/a     RAMB18E1/CLKARDCLK  n/a            2.944         11.110      8.166      RAMB18_X1Y14  u_mem/mem_reg/CLKARDCLK
Low Pulse Width   Slow    FDCE/C              n/a            0.500         5.555       5.055      SLICE_X47Y47  btn_prev_reg[0]/C
High Pulse Width  Slow    FDCE/C              n/a            0.500         5.555       5.055      SLICE_X47Y47  btn_prev_reg[0]/C



