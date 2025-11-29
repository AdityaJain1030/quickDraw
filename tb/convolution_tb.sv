//`define filter1_test
module convolution_tb;
        
        localparam n = 4;  // make sure to change this
        localparam k = 3;
        localparam s = 1;
        localparam N = 4; // data witdth
        localparam c_out = 32;    // number of output filter channels
        
        logic           clk = 0;
        logic reset, ce;
        logic           convolution_ready;
        logic [3:0]     relu_output_test [(n-k+1)*(n-k+1)];
        
        
        convolution #(.n(n), .k(k), .s(s), .N(N), .c_cout(c_out)) DUT(.*);
        
        always #5 clk = ~clk;
        
        
        int fd;
        initial begin
            reset <= 1;
            repeat (3) @(posedge clk);
            reset <= 0;
            ce <= 1;
            repeat (3) @(posedge clk);
            //repeat (10000) @(posedge clk);
            wait (convolution_ready == 1);
            `ifdef filter1_test
            fd = $fopen("C:/Users/NODDL/quickDraw/test_vectors/input_image_startfilter1_out.txt", "w");
            if (fd == 0) begin
                $display("ERORR COULD NOT OPEN FILE!");
                $finish;
            end
            
//            for (int i = 0; i < (n-k+1)*(n-k+1); i++) begin
//                for (int b = 0; b < 9; b++) begin
//                    $fwrite(fd, "%b", DUT.conv_output[i][b]);
//                end
//                if ((i+1) % (n-k+1) == 0) begin
//                    $fwrite(fd, "\n");
//                end
//            end
                for (int i = 0; i < (n-k+1)*(n-k+1); i++) begin
                    $fwrite(fd, "(x: %0d, y: %0d): ", i % 32, i / 32);
//                    for (int b = 8; b  9; b++) begin
                        $fwrite(fd, "%b", DUT.conv_output[i]);
//                    end
                    $fwrite(fd, "\n");
                end
            $fclose(fd);
            `endif
            #20;
            
            $finish;
        
        end
        
endmodule


module mac_unit_tb;
    localparam N = 4;
    logic   clk = 0;
    logic ce, reset;
    logic   a;
    logic [N-1:0] b;
    logic [2*N:0] c; 
    logic [2*N:0] mac_out;
    
    always #5 clk = ~clk;
    
    mac_unit_cheat DUT(.*);
    initial begin
         reset <= 0;
         repeat (3) @(posedge clk);
         ce <= 1;
         b <= 4'b1111;
         a <= 1'b1;
         c <= 9'd3;
         @(posedge clk);
         
        
        #10;
        $finish;
    
    
    end


endmodule

