module mult_unit_tb;
    localparam num_classes = 30;
    localparam flat_dim = 64;
    localparam DW = 4;
    localparam num_filters = 1;
    logic               clk = 0;
    always #5 clk = ~clk;
    logic  ce, rst;
    
    // input vector handshake signals
    logic [DW-1:0]      vec_in [flat_dim];
    logic               vec_in_valid;
    logic               vec_in_ready; 
    
    // handshake singals for the multiplication happening in between we will do 32 filter multiplcaitons
    logic               filter_mult_complete;
    
    
    // output prediction handshake signals (technically it will always be ready for an output anyways?
    logic               out_ready;
    logic               out_valid;    
    
    
    logic [$clog2(num_classes)-1:0] predicted_class;
    
    mult_unit#(num_classes, flat_dim, DW, num_filters) DUT (.*);
    
    
    
    
    initial begin
        rst <= 1;
        repeat (3) @(negedge clk);
        rst <= 0;
        vec_in_valid <= 1'b1;
        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/mult_test/big_multtest1_vector.txt", vec_in);
        repeat (5) @(negedge clk);
        vec_in_valid <= 1'b0;
        while (out_valid != 1'b1) begin
            @(negedge clk);
        end
        #30;
//        vec_in_valid <= 1'b0;
//        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/mult_test/vec_in2.txt", vec_in);
//        repeat(20) @(negedge clk);
//        vec_in_valid <= 1'b1;
//        repeat (5) @(negedge clk);
//        vec_in_valid <= 1'b0;
//        repeat (30) @(negedge clk);
//        out_ready <= 1;
//        repeat (2) @(negedge clk);
//        out_ready <= 0;
        $finish;
    end
    
    
    
    
    
    initial begin
        
    end
    
endmodule