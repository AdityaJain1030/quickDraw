/*

Timer GUI that is responsible for both the mapping and keeping track of internal time.

// the controller logic will decide which input from which BRAM to take and etc

outputs: Should just be the actual RGB for that block/pixels and etc we assume 160x120 and so each is 16


*/

`define ONE_SECOND 100_000_000      // for 100 MHz clock

module timer_gui#(parameter int MAX_COUNT = 20)(
        input   logic       clk, reset,
        input   logic [9:0] drawX, drawY,
        output  logic [3:0] timer_gui_r, timer_gui_g, timer_gui_b
    );
    
    // internal counter
    logic [$clog2(MAX_COUNT * `ONE_SECOND)-1:0] counter;
    
    always_ff @(posedge clk) begin
        if (reset)
            counter <= MAX_COUNT * `ONE_SECOND;
        else
            counter <= counter - 1;
    end
    
endmodule
