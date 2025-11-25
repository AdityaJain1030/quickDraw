/*

Credit to the DataBus inspired design

Shift In Shift Out Shift Register
*/
/*


DATA_WIDTH = input data width for each stage
Depth = number of stages/shifts 

Rightshift register MSB->LSB
*/

module SISO_shift_register#(parameter DATA_WIDTH = 8, DEPTH = 3)(
        input   logic                       clk, enable, reset,
        input   logic [DATA_WIDTH-1:0]      data_in,
        output  logic [DATA_WIDTH-1:0]      data_out
    );
    
    // actual logic with shift registers
    logic [DATA_WIDTH-1:0] sr [DEPTH-1:0];       // shift register
    
    
    always @(posedge clk) begin
        for (int i = 0; i < DEPTH; i++) begin
            if (reset)
                sr[i] <= '0;
            else if (i == 'd0)
                sr[i] <= data_in;
            else
                sr[i] <= sr[i-1];
        end    
    end
    
    assign data_out = sr[DEPTH-1];
    
endmodule
