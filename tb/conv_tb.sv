module conv_tb;

    localparam n = 32;    // n x n is input image/activation size
    localparam k = 3;    // k x k is kernel dimension (assume only square kernels)
    localparam f = 32;   // number of filters/out channels, we assume only one input channel
    localparam N = 4;  // data witdth
    localparam p = 1;    // padding, assumed to be 1
    
    
    localparam test_folder_name = "convtest4_full1/";
    
    // CHANGE THE NAME IF NEEDED
    localparam W_MEMFILE = {"C:/Users/NODDL/quickDraw/test_vectors/conv_test/", test_folder_name, "w_conv.txt"};
    localparam B_MEMFILE = {"C:/Users/NODDL/quickDraw/test_vectors/conv_test/", test_folder_name, "b_conv.txt"};
    
    //                        .MEMFILE(MEMFILE)) linear_weights (
    
    // CHANGE ME
    // 2 flat_dim, 3 classes
    
    logic               clk = 0;
    always #5 clk = ~clk;
    logic           rst, ce;
    logic [n-1:0]   img_in [n];
    logic           img_in_valid;
    logic           img_in_ready;   // convolver ready to accept a image
    

    logic           conv_ready;     // whether or not the next stage is ready to accept a convolution          
    logic           conv_valid;
    logic [N-1:0]   layer_output [n*n];
    
    
   
    
    
    int fd;
    
    localparam path = {"C:/Users/NODDL/quickDraw/test_vectors/conv_test/", test_folder_name};
    localparam prebias_out = {path, "gen_raw_conv_output.txt"};
    localparam postbias_out = {path, "gen_raw_conv_postbias_output.txt"};
    localparam clamped_out = {path, "gen_clamp_output.txt"};    // clamped with bias
    
    
    localparam input_file = {path, "test_input_img_packed.txt"};
    
    // temporary vector to hold all of the read memb
//    logic temp_vec_in [n*n];
//    initial begin
//        $readmemb(input_file, temp_vec_in);
//        for (int i = 0; i < n*n; i++) begin
//            img_in[i/n][i%n] = temp_vec_in[i];
//        end
//    end
    initial begin
        $readmemb(input_file, img_in);
    end
    
    
    
    convolver2 #(n, k, f, N, p, W_MEMFILE, B_MEMFILE) DUT (.*);
    
    string w;
    // number of filters already sepcified at top as gloabl
    task automatic test1(input int filter_num);
        int temp1, temp2;
        img_in_valid <= 1'b1;
        repeat (3) @(negedge clk);
        img_in_valid <= 1'b0;
        
        if (filter_num == 0) begin
             w = "w";
        end else begin
             w = "a";
        end
        while (conv_valid != 1'b1) begin
            @(negedge clk);
        end
        $display("ETNERED EHRE! THis is w: %s", w);
        fd = $fopen(prebias_out, w);
        if (fd == 0) begin
            $error("Could not open file!");
            $finish;
        end
        
        for (int i = 0; i < n*n; i++) begin
            $fwrite(fd, "%b\n", DUT.raw_conv_output[i]);
        end
        $fclose(fd);
        
        fd = $fopen(postbias_out, w);
        if (fd == 0) begin
            $error("Could not open file!");
            $finish;
        end
        
        for (int i = 0; i < n*n; i++) begin
            $fwrite(fd, "%b\n", DUT.conv_bias_out[i]);
        end
        $fclose(fd);   
        
        
        fd = $fopen(clamped_out, w);
        if (fd == 0) begin
            $error("Could not open file!");
            $finish;
        end
        
        for (int i = 0; i < n*n; i++) begin
            $fwrite(fd, "%b\n", DUT.layer_output[i]);
        end
        $fclose(fd); 
        
        $display("FINISHED HERE!");
        repeat (3) @(posedge clk);
        conv_ready <= 1'b1;
        repeat (3) @(posedge clk)
        conv_ready <= 1'b0; 
        
        
    endtask



    initial begin
        rst <= 1;
        repeat (3) @(negedge clk);
        rst <= 0;
        for (int i = 0; i < f; i++) begin
            test1(i);
        end
        #30;
        $finish;
    
    
    end

endmodule
