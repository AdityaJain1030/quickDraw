module custom_bram#(
    parameter ADDR_W = 10,
    parameter DATA_W = 4,
    parameter filetype = 0, // 0 means binary, 1 means hex
    parameter MEMFILE
)
(
        input   logic                   clk, en,
        input   logic [ADDR_W-1:0]      addr,
        output  logic [DATA_W-1:0]      dout
    );
    
    (* ram_style = "block" *)
    logic [DATA_W-1:0] mem [(2**ADDR_W)-1:0];
    
    always_ff @(posedge clk) begin
        if (en)
            dout <= mem[addr];
    end
    
    initial begin
//        if (filetype == 0) begin
//            $readmemb(MEMFILE, mem);    // synthesizable!
//        end
//        else if (filetype == 1) begin
//            $readmemh(MEMFILE, mem);
//        end
        $readmemb(MEMFILE, mem);
    end
    
    
endmodule


module custom_bram_top(
    input logic Clk,
        input logic reset_rtl_0,
        output logic [7:0] hex_segA,
        output logic [7:0] hex_segB
);
    logic [7:0] counter;
    always_ff @(posedge Clk) begin
        if (reset_rtl_0) begin
            counter <= '0;
        end
        else
            counter <= counter + 1;
    end
    (* keep = "true" *) 
    (* dont_touch = "true" *)
    custom_bram #(.ADDR_W(10), .DATA_W(8)) DUT (.clk(Clk), .en(1'b1), .addr(counter), .dout(hex_segA));

endmodule