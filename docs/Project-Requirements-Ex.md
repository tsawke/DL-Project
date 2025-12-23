# CS207 Project Notes (Markdown Version)

## General Notes 1 (Important)

### Development Board Pickup

1. Each group gets one development board. Please take good care of it. Any loss or damage must be compensated at full price.
2. Finish basic testing within one week after borrowing the board. If there is any issue, report the specific problem and replace it with the instructor in time. 

### Returning the Board

* Return the board after the defense, following later BB announcements. 

### Teaming Rules

1. All members must be present during the defense. If someone is absent, the team size is automatically reduced, and the 100% contribution is redistributed among the members who are actually present.
2. Teaming within the same lab section is recommended. Cross-section teams are allowed but not recommended (because everyone must attend the defense).
3. 3-person teams are recommended (2-person teams are allowed only in special cases, but not recommended).
4. The gap between the minimum and maximum contribution must not exceed 10%.

   * For 2-person teams, the extreme ratio is 45:55.
   * For 3-person teams, the extreme ratio is 30:30:40. 

### Splitting / Re-forming Teams

1. If a team must split for special reasons, all members must agree (preferably face-to-face or confirmed in the group chat). One member must email the lab instructor explaining the reason, and CC all team members.
2. Deadline for splitting teams: one week before the project defense. No split/re-form requests will be accepted after that.
3. Re-forming teams is negotiated by students. The final re-form result must be emailed to the lab instructor and CC all members. 

### Academic Integrity

* If you used online code or AI-generated code, you **must** disclose it (which part referenced online sources + URL; which part used AI + tool name + prompts).
* If you do not disclose it and plagiarism/AI-rate checks find high similarity or high AI rate, the work will be judged dishonest and **all functional scores (defense acceptance + bonus) will be 0**. 

---

## General Notes 2 (Important)

### Defense Schedule / Submission Deadlines / Coefficients

| Defense Type                                        | Code Submission Deadline                        |                      Early/Late Coefficient (× function acceptance score) | Architecture Doc Deadline   | Project Doc (Video) Deadline |
| --------------------------------------------------- | ----------------------------------------------- | ------------------------------------------------------------------------: | --------------------------- | ---------------------------- |
| Early defense (Week 15 lab)                         | Tue 13:00 (Week 15)                             |                                                                      1.05 | Tue 11:30 (Week 13 morning) | Sun 23:59 (Week 16)          |
| Normal defense (Week 16 lab)                        | Tue 13:00 (Week 16)                             |                                                                      1.00 | Same as above               | Same as above                |
| Late defense (scheduled after all late submissions) | Must submit by Sun 23:59 (Week 16), otherwise 0 | Wed 0.9 / Thu 0.8 / Fri 0.7 / Sat 0.6 / Sun 0.5 (deadline each day 23:59) | Same as above               | Same as above                |



### Grading Formula

* If the score exceeds 100, the overflow part is counted proportionally into the final grade.
* Individual project grade = Team score × Team size × Individual contribution percentage + Individual defense performance (5).
* Team score = Function acceptance score (90) × early/late coefficient (0.5~1.05) + Code style (2) + Architecture doc (3) + Project doc (10).
* Function acceptance score = Basic functions (80) + Bonus (10). 

**Example (as stated in the note)**

* For a 3-person team with contribution 1:1:1, defending in Week 15:
  (90×1.05 + 2 + 3 + 1) × 3 × 0.33 + 5 = 115 (rounded up if decimal). 

---

## Submission Requirements

### General

* Each team submits **one** set, in **two rounds**. Both submissions must be made by the **same** member, and the submitter information must be registered in the shared document. 

### Submission 1: Source Code

* Deadline: Tue 13:00 in the defense week (submit to BB).
* Content: Vivado project directory (make sure all source files are inside). To avoid oversized zip files, delete the `.runs` subdirectory before packaging.
* During defense: download the submitted project from BB and generate the bitstream **on-site** under inspector supervision. Test your submission in advance to ensure the generated bitstream can pass.
* Note: all Verilog code will be checked for similarity after the defense. 

**Zip naming**

* Format: `c<defense_time>_<student_ID_list>`
* Example: `c160278_A_B_C` (where `c160278` indicates the submission corresponding to the Week 16 Tue period 7–8 defense; A/B/C are teammate IDs). 

### Submission 2: Document + Video

* Deadline: Sun 23:59 (Week 16).
* Project document: PDF, named `d<defense_time>_<member_name_list>`. If there is no video, submit only the document.
* Video: only required for the convolution bonus part; teams without convolution bonus do not need to submit a video.
* Upload PDF and MP4 separately, named:

  * `d<defense_time>_<member_name_list>`
  * `v<defense_time>_<member_name_list>`
* Suggested video size ≤ 200MB (if larger, compress before uploading; Tencent Meeting recording is recommended). The video must include the on-board bonus demonstration. 

---

## Scoring Breakdown

### Base Components

* Base: Basic functions (80) + Code style (2) + Architecture doc (3) + Project doc (10) + Individual defense (5).
* Basic functions (80): Input generation & storage (25) + Output (10) + Basic computation (45).
* Code style (2): structure, parameters, comments, proper use of always blocks.
* Architecture doc (3): the group discussion/design submitted in Week 13.
* Project doc (10): may be Chinese or English; do not screenshot Vivado circuit diagrams; do not paste large blocks of code; see “Project Document Requirements”.
* Individual defense (5): Q&A during the project presentation. 

### Bonus (max 10)

* Output alignment (2), parameter configuration (4), convolution (10), application development (2–6).
* Multiple bonuses can be implemented, but total bonus ≤ 10. 

### Application Development (any language/framework allowed)

* Build a UI that can replace the serial debug tool to improve user experience; the circuit must still be compatible with the serial debug tool tests.
* Or other HW/SW co-design ideas (e.g., interaction via FPGA peripherals like Bluetooth).
* Or build an application with LLM support to help learning digital logic / lab concepts or increase classroom interaction (example: `https://fsm-architect.pages.dev/`). Demo inside an AI tool is acceptable; deployment not required for now.
* A video is required to demonstrate the idea and interaction. Outstanding ideas may be credited on the course website and receive extra points (with permission). 

---

## Project Document Requirements (10 pts)

* Developer info: each member’s student ID, name, responsibilities, contribution percentage.
* Plan & implementation timeline; version change log (include GitHub repo link and commit history if any) (2).
* Architecture description: improved final solution based on the Week 13 architecture doc (3).
* Open-source & AI support (2):

  * If using online code, explain what it helped and inspired.
  * If using AI-generated code, specify which parts involved AI, list the AI tool(s) and prompts, and explain improvements/inspirations.
* Bonus implementation notes: required if you implement any bonus; missing this section makes bonus score × 0.5.

  * Output alignment (3.1) & parameter configuration (3.2): briefly explain design ideas and relationships with surrounding modules.
  * Application development (latest 3.4): this part can be replaced by video; show operation, tech stack, and development method in the video.
  * Convolution (3.3): this part is replaced by PPT + video.
* Issues & summary (3): problems encountered, thinking, and summary.
* Note: keep it concise; Chinese is allowed; no Vivado circuit screenshots; no large code blocks. 

---

## Final Defense Requirements

### Before the Defense

* Equipment: prepare **two** computers with Vivado installed (programming FPGA and code Q&A can proceed in parallel; two machines help testing).
* Register defense time/order in the shared document. 

### During the Defense

* Follow the registered time/order.
* Two parts: demo + Q&A. All members must be present and answer questions.
* Generate the bitstream on-site and test it on the development board. 

### Reminders

* Download your submitted project from BB and generate the bitstream on-site under inspector supervision; test your submission in advance.
* Only **one** on-board test chance. If a function fails on-site, that function’s score is 0.
* Two special cases (defense time rescheduled; coefficient depends on code submission time):

  1. If the board cannot work at all, grading is based on simulation: simulation score = on-board score × 0.3, and you must provide your own testbench.
  2. If the project cannot use UART transfer as required and also cannot use keyboard input / VGA output, the related function score × 0.6. 
