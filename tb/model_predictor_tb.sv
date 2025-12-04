module model_predictor_tb;

    logic                               clk = 0;
    logic rst, ce;
    logic [31:0]                        model_input [31:0];
    logic [$clog2(30):0]                model_output_ext;    // model_output_ext to outside world   

    always #5 clk = ~clk;
    
    model_predictor DUT (.*);
    
    localparam cycles = 400_000;
    initial begin
        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/full_test/test4/test_input_img_packed.txt", model_input);
    end
    
    initial begin
        rst <= 1;
        ce <= 1;
        repeat (3) @(negedge clk);
        rst <= 0;
//        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/model_predictor_test/input_img1.txt", model_input);
//        while (DUT.model_output_valid != 1'b1)
//            @(negedge clk);
//        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/model_predictor_test/input_img2.txt", model_input);
//        @(negedge clk);
//        while (DUT.model_output_valid != 1'b1)
//            @(negedge clk);
        
//        $readmemb("C:/Users/NODDL/quickDraw/test_vectors/model_predictor_test/input_img3.txt", model_input);
//        @(negedge clk);
//        while (DUT.model_output_valid != 1'b1)
//            @(negedge clk);
        
        @(negedge clk);
        while (DUT.model_output_valid != 1'b1)
            @(negedge clk);
//        #10000000;
        while (DUT.model_output_valid != 1'b1)
            @(negedge clk);
         #50;
        $finish;
    end
    
endmodule
