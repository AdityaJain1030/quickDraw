/*

Contains CNN accelerator as well as times the predictions
*/
module model_predictor#(
    parameter num_classes = 30,
    parameter W_MEMFILE_CONV = "C:/Users/NODDL/quickDraw/test_vectors/original_weights/MNIST_WEIGHTS2/w_conv.txt",
    parameter B_MEMFILE_CONV = "C:/Users/NODDL/quickDraw/test_vectors/original_weights/MNIST_WEIGHTS2/b_conv.txt",
    parameter MULT_MEMFILE = "C:/Users/NODDL/quickDraw/test_vectors/original_weights/MNIST_WEIGHTS2/w_fc.txt" 
)
(
        input   logic                               clk, rst, ce,
        input   logic [31:0]                        model_input [31:0],
        output  logic [$clog2(num_classes)-1:0]       model_output_ext    // model_output_ext to outside world
    );
    
    
    localparam ONE_SEC = 100_000_000;   // 100 MHz clock, takes ONE_SEC
    localparam TENTH_SEC = 10_000_000;  // ONE_SEC / 10; tenth of a second (0.1 sec)
    localparam TEST_SEC = 1000;         //
    
    // CHANGE ME
    localparam COUNTER_SEC = TEST_SEC;
    
    
    logic model_output_ready;   // we will assert this once the couunter reaches a certain number
    
    logic [$clog2(num_classes)-1:0] model_output;
    logic model_output_valid;
    
    logic [$clog2(COUNTER_SEC)-1:0] counter;  // we will assert and output every 2 seconds
    
    
    cnn_engine #(.W_MEMFILE_CONV(W_MEMFILE_CONV), .B_MEMFILE_CONV(B_MEMFILE_CONV), .MULT_MEMFILE(MULT_MEMFILE)) cnn_engine_inst (.*);
    
    
    typedef enum logic [2:0] {INCREMENTING, WAITING} state; // while waiting, once it becoems valid then we send out the model_output_ext
    
    state state_c, state_n;
    
    always_ff @(posedge clk) begin
        if (rst) begin
            state_c <= INCREMENTING;
        end
        else if (ce) begin
            state_c <= state_n;
        end
    end
    
    always_comb begin
        state_n = state_c;
        case (state_c)
            INCREMENTING: begin
                if (counter == COUNTER_SEC) begin
                    state_n = WAITING;
                end
            end
            WAITING: begin
                if (model_output_valid) begin
                    state_n = INCREMENTING;
                end
            end
        endcase
    
    end
    
    
    always_ff @(posedge clk) begin
        if (rst) begin
            counter <= '0;
        end
        else if (state_c == INCREMENTING) begin
            counter <= counter + 1;
        end
        else if (state_c == WAITING) begin
            counter <= '0;
        end
    end
    
    // handshaking signal
    assign model_output_ready = (state_c == WAITING);   // while in waiting state, model_output is ready
    // even if model outpu valid before this we ened to neter wiatign state then model_outptu is rayd and then wait anotehr clokc which gives time to set model_outptu_Ext
    
    // output logic
    
    always_ff @(posedge clk) begin
        if (rst) begin
            model_output_ext <= '0;
        end else begin  // always latch?
            model_output_ext <= model_output;
        end
    end
    
    
    
endmodule
