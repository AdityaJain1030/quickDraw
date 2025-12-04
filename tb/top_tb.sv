module top_tb;
    logic Clk = 0;
    always #5 Clk = ~Clk;
    logic reset_rtl_0;
    
    
    localparam PREDICT_ONE = 400_000;
    
    mb_usb_hdmi_top DUT (.Clk, .reset_rtl_0);
    
    initial begin
        reset_rtl_0 <= 1;
        repeat (3) @(negedge Clk);
        reset_rtl_0 <= 0;
        
        repeat (2 * PREDICT_ONE) @(negedge Clk);
        $finish;
    
    
    end
endmodule
