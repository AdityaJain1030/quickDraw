module cnn_engine_top(
    input   logic Clk,
    input logic reset_rtl_0,
    output logic [7:0] hex_segA,
    output logic [7:0] hex_segB
);
    logic clk, rst, ce;
    assign clk = Clk;
    assign rst = reset_rtl_0;
    
    logic [31:0]                        model_input [31:0];
    logic                               model_output_ready;
    logic [$clog2(30):0]                model_output;
    logic                               model_output_valid;
    
    
    initial begin
        automatic logic [3:0] temp [32*32];
        $readmemh("C:/Users/NODDL/quickDraw/test_vectors/full_test/test1/test_input_img.txt", temp);
        for (int i = 0; i < 32*32; i++) begin
            model_input[i/32][i%32] = temp[i];
        end
    end
    
    assign hex_segA = model_output;
    assign hex_segB[0] = model_output_valid;
    assign model_output_ready = 1'b1;
    assign ce = 1'b1;
    
    (* DONT_TOUCH = "yes" *)
    cnn_engine DUT (.*);
endmodule




// we assume c_in = 1
/*


Instead of parallel we will do 1 whole filter at a time until we reach the matrix multiplication

basically our whole model. It will take in 32x32 input image and output will be a predicted class
parameter num_classes = 30,
    parameter flat_dim = 64,
    parameter DW = 4,
    parameter num_filters = 32,
    parameter MEMFILE = ""
*/
module cnn_engine #(
    parameter n = 32,    // input image size (32x32)
    parameter k = 3,    // convolution kernel window (3x3)
    parameter f = 32,   // number of filters we will have
    parameter N = 4,    // also DW (data width)
    parameter p = 1,    // padding is 1
    parameter w = 4,    // window size for pooling (4x4)
    parameter num_classes = 30,
    parameter flat_dim = 64,
    parameter W_MEMFILE_CONV = "C:/Users/NODDL/quickDraw/test_vectors/full_test/test1/w_conv.txt",
    parameter B_MEMFILE_CONV = "C:/Users/NODDL/quickDraw/test_vectors/full_test/test1/b_conv.txt",
    parameter MULT_MEMFILE = "C:/Users/NODDL/quickDraw/test_vectors/full_test/test1/w_fc.txt"                 // multiplciation memfile, includes both bias and weights
)(
    input       logic                               clk, rst, ce,
    input       logic [31:0]                        model_input [31:0],
    input       logic                               model_output_ready,     // ready to take in the model output
    output      logic [$clog2(num_classes)-1:0]     model_output,
    output      logic                               model_output_valid       // output of model is valid
    
);
    /*
        READY means model ready to accept input (different convetnion then other modules
        FIRST_LAYER: Convolution + ReLU
        POOLING: Literally just Pooling
        SECOND_LAYER: Multiplication + Argmax
        OUT_VALID: Prediction is valid
        
        // we will be cycling between teh FIRST_LAYER and SECOND_LAYER, 
        // the second_layer will have an "out_valid" i.e. when we reach second_layer either it will be in the IDLE state
        // or it will be showing out_valid. So we know once we start we will keep on going. hence we DO NOT need an internal 
        counter but rather can rely on handshake signals hopefully
        
        // it seems handshake singals can cover it?
    */

    typedef enum logic [3:0] {READY, RUN, CLEANUP} state;
    
    state state_c, state_n;
    
    always_ff @(posedge clk) begin
        if (rst) begin
            state_c <= CLEANUP;
        end 
        else if (ce) begin
            state_c <= state_n;
        end
    end
    
    always_comb begin
        state_n = state_c;
        case (state_c)
            READY: state_n = RUN;
            RUN: begin
                if (model_output_ready == 1'b1 && model_output_valid == 1'b1) begin
                    state_n = CLEANUP;
                end
                else
                    state_n = RUN;
            end
            CLEANUP: state_n = READY;
        endcase
    end
    
    
    // handshake signals/ submodule signals declarations
    
    // convolution
    /*
        STUPID ASS BUGF. BECAUSE OUR CONVOLER INPUT IS logic [n-1:0] img_in [n] so technically
        if we declare outisde signal as logic [n-1:0] img_in [n-1:0]
        what happens is:
        
        conv_sig   | outside sig (that is img_in [n-1:0])
        img_in[0] = img_in[n-1]
        img_in[1] = img_in[n-2]
        ....
    */
    logic [n-1:0]   img_in [n];     // bits are reversed?
    logic           img_in_valid;   // 1 input image is valid         1
    logic           img_in_ready;   // convolver ready to accept a image
    
    
    // when conv_ready is asserted and conv is valid, we assume model will start processing next layer/filter
    logic           conv_ready;     // 2 whether or not the next stage is ready to accept a convolution, conv_ready is based upon whether or not POOLER IS READY!         
    logic           conv_valid;     // 2
    logic [N-1:0]   layer_output [n*n];             // assigned
    
    
    // pooler
    logic           activation_in_valid;            //  2 input to pooler
    logic           activation_out_ready;           //  3 multready to accept output from pooler
    logic [N-1:0]   activation_in [n*n];            // assigned
    logic [N-1:0]   activation_out [(n/w)*(n/w)];   // assigned
    logic           activation_out_valid;           // 3 output of pooler
    logic           activation_in_ready;            // 2
    
    
    // matrix mult
    
    // input vector handshake signals
    logic [N-1:0]       vec_in [flat_dim]; // assigned
    logic               vec_in_valid;   // 3
    logic               vec_in_ready;   // 3 when vec_in_valid AND vec_in_ready we move onto next stage!
    
    // handshake singals for the multiplication happening in between we will do 32 filter multiplcaitons
    logic               filter_mult_complete;
    
    
    //  prediction handshake signals (technically it will always be ready for an  anyways?
    logic               out_ready;  // 4 we are ready for the output 
    logic               out_valid;  // 4, output is valid
    logic [$clog2(num_classes)-1:0] predicted_class;
    
    
    
    
    // conv and module handshake 1
    assign img_in_valid = (state_c == READY);
    
    // conv & pool handshake 2
    
    // when both activation_in_valid, activation_in_ready is asserted we can move onto next stage, which is POOLER!
    assign conv_ready = activation_in_ready;
    assign activation_in_valid = conv_valid;
    
    // pool and mult handshake 3
    assign vec_in_valid = activation_out_valid;
    assign activation_out_ready = vec_in_ready;
    
    
    // mult and module handshake 4
    assign out_ready = model_output_ready; // 4
    assign model_output_valid = out_valid;
    
    // connect the layer outputs and inputs
    always_comb begin
        for (int i = 0; i < n; i++) begin
            img_in[i] = model_input[i];
        end
    end
    
    always_comb begin
        for (int i = 0; i < n*n; i++) begin
            activation_in[i] = layer_output[i];
        end
    end
    
    always_comb begin
        for (int i = 0; i < flat_dim; i++) begin
            vec_in[i] = activation_out[i];
        end
    end
    
    assign model_output = predicted_class;
    
    
    
    
    
    
    // module declarations
    convolver2 #(.W_MEMFILE(W_MEMFILE_CONV), .B_MEMFILE(B_MEMFILE_CONV)) conv_inst (.*);
    pooler      pool_inst(.*);
    mult_unit #(.MEMFILE(MULT_MEMFILE))  mult_inst (.*);
    
    
endmodule