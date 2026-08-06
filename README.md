# COUNTER_FPGA_1_to10
 This design implements a dual-digit decimal counter on an FPGA with two 7-segment displays and a row of LEDs. The counter counts up to a specific threshold and then transitions to a static "Finished" state, spelling out a word across the displays. 


Functional Blocks Breakdown
1. Reset Button Debouncer Physical buttons often "bounce" (rapidly connect and disconnect) when pressed, which can cause erratic behavior in digital logic. This block uses a 20-bit counter to wait for the button signal to stabilize. Once stable, it uses edge-detection to produce a clean, single-clock-cycle pulse (rst_pressed) to reset the system.
2. Timer / Clock Divider This block creates a slower "tick" to drive the counter so human eyes can track it.
Note on Timing: The comment in the code says "1 Second Tick", but the logic counts to 33,333,332 using a 100 MHz clock. This actually generates a tick every 0.33 seconds (roughly 3 Hz). If you want a true 1-second tick, you will need to change the threshold to 99,999,999.
3. Main Counter State Machine This is the core logic of the design, keeping track of two separate values:
Right Counter (right_count): Starts at 1 and increments on every timer tick. When it reaches 10, it resets to 1 and triggers the Left Counter to increment.
Left Counter (left_count): Starts at 0. It increments every time the Right Counter rolls over from 10. The current value of this counter is also continuously routed to the 4-bit GPIO_LED output.
Finished State: When the Left Counter reaches 9 and the Right Counter hits 10, the system sets an is_finished flag and stops counting.
4. 7-Segment Decoder ROM This function (encode_char) acts as a lookup table. It takes a 5-bit input value and outputs the correct 8-bit active-low pattern to turn on the appropriate LEDs on the 7-segment displays. It is programmed to display the numbers 0-9, as well as the specific letters F, I, n, S, H, E, d.
5. Anode Multiplexer Because the 7-segment displays share data lines, they cannot all be turned on at the same time. This block uses a 17-bit counter to cycle through the active anodes at roughly 3 kHz. By rapidly switching which digit is powered and updating the segment data simultaneously, persistence of vision makes it look like multiple digits are lit up at once.
While Counting: It displays the current left_count on the left block and right_count on the right block. It successfully handles showing "10" by utilizing two digits on the respective display block.
When Finished: The multiplexer overrides the numbers and displays the letters "S H E d" on the left block and "F I n I" on the right block, visually spelling out "FInISHEd" across the board.
