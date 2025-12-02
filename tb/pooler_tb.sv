`define initial_test1

module pooler_tb;
    localparam n = 32;   // size of input 
    localparam w = 4;   // size of pooling window
    localparam N = 4;
    
    //edit me
    localparam NUM_TESTS = 20;
    localparam test_folder_name = "pool_test2_32_4_20/";
    logic           clk = 0;
    logic           ce, rst; 
    logic           activation_in_valid;
    logic           activation_out_ready;
    logic [N-1:0]   activation_in [n*n];
    logic [N-1:0]   activation_out [(n/w)*(n/w)];
    logic           activation_out_valid;
    logic           activation_in_ready;
    
    
    always #5 clk = ~clk;
    
    
    pooler #(.n(n), .N(N), .w(w)) DUT(.*);
    
    
    localparam path = "C:/Users/NODDL/quickDraw/test_vectors/pool_test/";
    
    localparam input_file = {path, test_folder_name, "input.txt"};
    localparam output_file = {path, test_folder_name, "output.txt"};
    
    
    logic [N-1:0]   activation_in_test [n*n*NUM_TESTS];      
    initial begin
        $readmemh(input_file, activation_in_test);
    end
    
    string write_perm;
    int fd;
    task test1(input int test_num);
        while (activation_in_ready != 1'b1)
            @(negedge clk);
        for (int i = 0; i < n*n; i++) begin
            activation_in[i] <= activation_in_test[i + test_num*n*n];
        end
        activation_in_valid <= 1'b1;
        @(negedge clk);
        activation_in_valid <= 1'b0;
        while (activation_out_valid != 1'b1) begin
            @(negedge clk);
        end
        
        if (test_num == 0) begin
            write_perm = "w";
        end
        else
            write_perm = "a";
        fd = $fopen(output_file, write_perm);
        if (fd == 0) begin
            $error("Could not open file");
            $finish;
        end
        for (int i = 0; i < (n/w)*(n/w); i++) begin
            $fwrite(fd, "%h\n", activation_out[i]);
        end
        
        $fclose(fd);
        
        activation_out_ready <= 1'b1;
        repeat (2) @(negedge clk);
        activation_out_ready <= 1'b0;
        @(negedge clk);
    
    endtask
    
    initial begin
        rst <= 1'b1;
        ce <= 1;
        repeat (3) @(negedge clk);
        rst <= 1'b0;
        for (int i = 0; i < NUM_TESTS; i++) begin
            test1(i);
        end
        #20;
        $finish;
    
    end
    
     
    //logic [N-1:0]   activation_in2 [n*n];
//    string full_path;
//    task set_activation(input string test_file);
//        activation_in_ready <= 1;
//        full_path = {"C:/Users/NODDL/quickDraw/test_vectors/pool_test/", test_file, ".txt"};
//        $readmemh(full_path, activation_in_test);
//        for (int i = 0; i < n*n; i++) begin
//            activation_in[i] = activation_in_test[i];
//        end
//        while (pooler_ready != 1'b1)
//            @(posedge clk);
//        @(posedge clk);
//        activation_in_ready <= 0;
//    endtask
    
//    `ifdef initial_test1
//    initial begin
//        rst <= 1;
//        ce <= 1;
//        activation_out_accepted <= 0;
//        repeat (3) @(posedge clk);
//        rst <= 0;
//        set_activation("activation_in1");
//        while (activation_out_ready != 1'b1)
//            @(posedge clk);
//        $display("Time: %0t", $time);
//        repeat (4) @(posedge clk);
//        activation_out_accepted <= 1'b1;
//        set_activation("activation_in2");
//        while( activation_out_ready != 1'b1)
//            @(posedge clk);
//        $finish;
//    end
//    `endif

endmodule
