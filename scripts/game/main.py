import pygame
import torch
import torch.nn as nn
import torch.nn.functional as F
import numpy as np
import sys
import os

# ==========================================
# CONFIGURATION
# ==========================================
MODEL_PATH = "quickdraw_int_only_best(2).pth"  # Ensure this file exists
BEST_SHIFT_L1 = 1  # Set this to the integer found in your calibration sweep
WINDOW_WIDTH = 800
WINDOW_HEIGHT = 600
GRID_SIZE = 32
CELL_SIZE = 14
DRAW_OFFSET_X = 50
DRAW_OFFSET_Y = 50

# Hardware Export Config
WEIGHT_BITS = 8         # Standard weight width
CONV_ACCUM_BITS = 32    # Accumulator width for Conv
OUT_BITS = 32           # Accumulator width for FC

CLASSES = [
    'apple', 'book', 'bowtie', 'candle', 'cloud',
    'cup', 'door', 'envelope', 'eyeglasses', 'guitar',
    'hammer', 'hat', 'ice cream', 'leaf', 'scissors',
    'star', 'tree', 't-shirt', 'umbrella', 'wheel',
    'airplane', 'banana', 'baseball', 'bird', 'camera',
    'car', 'clock', 'diamond', 'fish', 'flower'
]

CLASSES = [str(x) for x in range(30)]

NUM_CHANNELS = 32
KERNEL_SIZE = 3

# ==========================================
# HELPER FUNCTIONS (FOR EXPORT)
# ==========================================
def to_twos_complement(val, bits):
    """Converts integer to binary string (2's complement)."""
    val = int(val)
    mask = (1 << bits) - 1
    val = val & mask
    format_str = f'{{0:0{bits}b}}'
    return format_str.format(val)

def save_image_packed(matrix, filename, bits):
    """Saves image rows packed (Right pixel = LSB)."""
    height, width = matrix.shape
    with open(filename, 'w') as f:
        for r in range(height):
            row_vals = []
            for c in range(width):
                val = matrix[r][c].item()
                bin_str = to_twos_complement(val, bits)
                row_vals.append(bin_str)

            # REVERSE: Col 0 goes to the Right (LSB position in a register)
            # JOIN: No spaces
            row_str = "".join(reversed(row_vals))
            f.write(f"{row_str}\n")
    print(f"Saved {filename}")

def write_txt(filename, data, bits):
    """Writes data to a plain text file (1 binary string per line)."""
    flat_data = data.flatten()
    with open(filename, 'w') as f:
        for val in flat_data:
            bin_str = to_twos_complement(val, bits)
            f.write(f"{bin_str}\n")
    print(f"Saved {filename}")

# ==========================================
# MODEL DEFINITION
# ==========================================
class IntegerFPGA_Model(nn.Module):
    def __init__(self, num_classes=30, shift1=0):
        super().__init__()
        self.conv1 = nn.Conv2d(1, NUM_CHANNELS, kernel_size=KERNEL_SIZE, padding=KERNEL_SIZE//2)
        self.fc1 = nn.Linear(NUM_CHANNELS * 8 * 8, num_classes)
        self.shift1 = shift1

    def load_and_prep_weights(self, path):
        if not os.path.exists(path):
            print(f"WARNING: Weights file '{path}' not found! Using Random Weights.")
            return
            
        print(f"Loading weights from {path}...")
        state_dict = torch.load(path, map_location='cpu')
        self.load_state_dict(state_dict)

        # Cast to Float for simulation, but keep integer values
        self.conv1.weight.data = self.conv1.weight.data.float()
        if self.conv1.bias is not None:
            self.conv1.bias.data = self.conv1.bias.data.float()

        self.fc1.weight.data = self.fc1.weight.data.float()
        if self.fc1.bias is not None:
            self.fc1.bias.data = self.fc1.bias.data.float()
        print("Weights loaded.")

    def forward(self, x):
        x_val = x.round()
        acc1 = self.conv1(x_val)
        acc1 = acc1.int() # Snap to int
        acc1 = F.relu(acc1)
        scaled1 = acc1 >> self.shift1 # Bitshift
        layer1_out = scaled1.clamp(0, 7) # Clamp 3-bit
        
        # Pooling
        pool_out = F.max_pool2d(layer1_out.float(), kernel_size=4, stride=4).int()
        flat_out = pool_out.view(pool_out.size(0), -1)
        
        # FC Layer
        acc2 = self.fc1(flat_out.float())
        acc2 = acc2.int() # Snap to int
        return acc2

# ==========================================
# GAME LOGIC
# ==========================================
class DrawApp:
    def __init__(self):
        pygame.init()
        self.screen = pygame.display.set_mode((WINDOW_WIDTH, WINDOW_HEIGHT))
        pygame.display.set_caption("FPGA Integer Model Inference")
        self.clock = pygame.time.Clock()
        self.font = pygame.font.SysFont("Arial", 20)
        self.font_big = pygame.font.SysFont("Arial", 32, bold=True)
        
        # The drawing grid (0.0 or 1.0)
        self.grid = np.zeros((GRID_SIZE, GRID_SIZE), dtype=np.float32)
        
        # Initialize Model
        self.device = torch.device('cpu') 
        self.model = IntegerFPGA_Model(num_classes=30, shift1=BEST_SHIFT_L1)
        self.model.load_and_prep_weights(MODEL_PATH)
        self.model.to(self.device)
        self.model.eval()
        
        self.prediction_text = "Draw something..."
        self.scores = []

    def get_top3_filename_string(self, scores):
        """Helper to generate 'class1_score_class2_score...' string."""
        top3_indices = scores.argsort()[-3:][::-1]
        parts = []
        for idx in top3_indices:
            # Remove spaces from class names (e.g. 'ice cream' -> 'icecream')
            clean_name = CLASSES[idx].replace(" ", "")
            score = int(scores[idx])
            parts.append(f"{clean_name}_{score}")
        return "_".join(parts) + ".txt"

    def export_debug_data(self):
        """
        Runs manual forward pass, creates folder based on top scores,
        and saves intermediate files (including image with custom name).
        """
        print("\n=== STARTING HARDWARE EXPORT ===")
        
        # 1. PREPARE DATA
        input_tensor = torch.from_numpy(self.grid).unsqueeze(0).unsqueeze(0)
        input_tensor = input_tensor.transpose(2, 3) 
        
        # 2. RUN MANUAL SIMULATION
        # -- Weights --
        conv_w = self.model.conv1.weight.data.numpy().astype(int)
        conv_b = self.model.conv1.bias.data.numpy().astype(int)
        
        fc_w = self.model.fc1.weight.data.numpy().astype(int)
        fc_w_hw = fc_w.T 
        fc_b = self.model.fc1.bias.data.numpy().astype(int)
        
        # -- Forward Pass --
        conv_raw = F.conv2d(input_tensor, self.model.conv1.weight, bias=None, padding=KERNEL_SIZE//2).int()
        conv_bias = F.conv2d(input_tensor, self.model.conv1.weight, bias=self.model.conv1.bias, padding=KERNEL_SIZE//2).int()
        
        relu_out = F.relu(conv_bias)
        shift_out = torch.bitwise_right_shift(relu_out, self.model.shift1)
        clamp_out = torch.clamp(shift_out, 0, 7)
        
        pool_out = F.max_pool2d(clamp_out.float(), kernel_size=4, stride=4).int()
        flat_out = pool_out.view(pool_out.size(0), -1)
        
        input_vec = flat_out.numpy()
        fc_raw_np = np.dot(input_vec, fc_w_hw)
        fc_final_np = fc_raw_np + fc_b.reshape(1, -1)
        
        # 3. DETERMINE NAMES
        final_scores = fc_final_np.flatten()
        
        # Generate the specific image filename requested
        # Format: pred1_score_pred2_score_pred3_score.txt
        image_filename = self.get_top3_filename_string(final_scores)

        # Generate folder name (similar to image name but with prefix)
        folder_name = "output_" + image_filename.replace(".txt", "")
        
        # Create Directory
        if not os.path.exists(folder_name):
            os.makedirs(folder_name)
            print(f"Created directory: {folder_name}")
        else:
            print(f"Using directory: {folder_name}")

        # 4. WRITE FILES
        print("Writing files...")
        
        # Weights
        write_txt(os.path.join(folder_name, "w_conv.txt"), conv_w, bits=WEIGHT_BITS)
        write_txt(os.path.join(folder_name, "b_conv.txt"), conv_b, bits=WEIGHT_BITS)
        write_txt(os.path.join(folder_name, "w_fc.txt"), fc_w_hw, bits=WEIGHT_BITS)
        write_txt(os.path.join(folder_name, "b_fc.txt"), fc_b, bits=WEIGHT_BITS)
        
        # Layers
        # SAVE IMAGE WITH CUSTOM NAME HERE
        save_image_packed(input_tensor.squeeze().int(), os.path.join(folder_name, image_filename), bits=1)
        
        write_txt(os.path.join(folder_name, "test_layer1_conv_raw.txt"), conv_raw.numpy(), bits=CONV_ACCUM_BITS)
        write_txt(os.path.join(folder_name, "test_layer1_conv_bias.txt"), conv_bias.numpy(), bits=CONV_ACCUM_BITS)
        write_txt(os.path.join(folder_name, "test_layer1_clamped.txt"), clamp_out.numpy(), bits=WEIGHT_BITS)
        write_txt(os.path.join(folder_name, "test_layer1_pool.txt"), pool_out.numpy(), bits=WEIGHT_BITS)
        write_txt(os.path.join(folder_name, "test_layer2_input_flat.txt"), flat_out.numpy(), bits=WEIGHT_BITS)
        write_txt(os.path.join(folder_name, "test_layer2_fc_raw.txt"), fc_raw_np, bits=OUT_BITS)
        write_txt(os.path.join(folder_name, "test_layer2_fc_final.txt"), fc_final_np, bits=OUT_BITS)
        
        # Result Summary
        pred_idx = np.argmax(final_scores)
        with open(os.path.join(folder_name, "test_result_argmax.txt"), "w") as f:
            f.write(f"Index: {pred_idx}\nValue: {final_scores[pred_idx]}\nClass: {CLASSES[pred_idx]}")
            
        self.prediction_text = f"EXPORTED: {folder_name}"
        print(f"\n=== EXPORT COMPLETE ===")
        print(f"Image Saved as: {image_filename}")


    def save_bitmap(self, direction="L"):
        """ Saves grid to pred1_score_pred2_score_pred3_score.txt """
        
        # 1. Run inference to get scores for naming
        input_tensor = torch.from_numpy(self.grid).unsqueeze(0).unsqueeze(0)
        input_tensor = input_tensor.transpose(2, 3)
        
        with torch.no_grad():
            outputs = self.model(input_tensor)
            scores = outputs[0].numpy()
        
        # 2. Generate Filename
        filename = self.get_top3_filename_string(scores)
        
        # 3. Save
        with open(filename, "w") as f:
            print(f"# 32x32 Bitmap - Scan: {'Left->Right' if direction == 'L' else 'Right->Left'}\n")
            for row in range(GRID_SIZE):
                line_str = ""
                if direction == "L":
                    cols = range(GRID_SIZE)
                else:
                    cols = range(GRID_SIZE - 1, -1, -1)
                
                for col in cols:
                    val = 1 if self.grid[row, col] > 0.5 else 0
                    line_str += str(val)
                f.write(line_str + "\n")
        
        print(f"Saved {filename} ({direction})")
        self.prediction_text = f"Saved: {filename}"

    def infer(self):
        input_tensor = torch.from_numpy(self.grid).unsqueeze(0).unsqueeze(0)
        input_tensor = input_tensor.transpose(2, 3)
        
        with torch.no_grad():
            outputs = self.model(input_tensor)
            scores = outputs[0].numpy()
            pred_idx = np.argmax(scores)
            pred_class = CLASSES[pred_idx]
            pred_score = scores[pred_idx]
            
            self.prediction_text = f"{pred_class.upper()}"
            top3_indices = scores.argsort()[-3:][::-1]
            self.scores = [(CLASSES[i], scores[i]) for i in top3_indices]
            print(f"Pred: {pred_class} (Score: {pred_score})")

    def run(self):
        running = True
        drawing = False
        erasing = False

        while running:
            self.screen.fill((30, 30, 30))

            # Event Handling
            for event in pygame.event.get():
                if event.type == pygame.QUIT:
                    running = False
                elif event.type == pygame.MOUSEBUTTONDOWN:
                    if event.button == 1:
                        drawing = True
                    elif event.button == 3:
                        erasing = True
                    self.handle_input() 
                elif event.type == pygame.MOUSEBUTTONUP:
                    drawing = False
                    erasing = False
                    self.infer() 
                elif event.type == pygame.MOUSEMOTION:
                    if drawing or erasing:
                        self.handle_input(erasing)
                elif event.type == pygame.KEYDOWN:
                    if event.key == pygame.K_c:
                        self.grid = np.zeros((GRID_SIZE, GRID_SIZE), dtype=np.float32)
                        self.prediction_text = "Cleared"
                        self.scores = []
                    elif event.key == pygame.K_SPACE:
                        self.infer()
                    elif event.key == pygame.K_l:
                        self.save_bitmap("L")
                    elif event.key == pygame.K_r:
                        self.save_bitmap("R")
                    # === EXPORT TRIGGER ===
                    elif event.key == pygame.K_e:
                        self.export_debug_data()

            # Draw UI
            self.draw_grid_visuals()
            self.draw_info()

            pygame.display.flip()
            self.clock.tick(60)

        pygame.quit()
        sys.exit()

    def handle_input(self, erase=False):
        mx, my = pygame.mouse.get_pos()
        grid_pixel_width = GRID_SIZE * CELL_SIZE
        if (DRAW_OFFSET_X <= mx < DRAW_OFFSET_X + grid_pixel_width and
            DRAW_OFFSET_Y <= my < DRAW_OFFSET_Y + grid_pixel_width):
            col = (mx - DRAW_OFFSET_X) // CELL_SIZE
            row = (my - DRAW_OFFSET_Y) // CELL_SIZE
            self.grid[row, col] = 0.0 if erase else 1.0

    def draw_grid_visuals(self):
        pygame.draw.rect(self.screen, (255, 255, 255), 
                         (DRAW_OFFSET_X - 2, DRAW_OFFSET_Y - 2, 
                          GRID_SIZE * CELL_SIZE + 4, GRID_SIZE * CELL_SIZE + 4), 2)
        for r in range(GRID_SIZE):
            for c in range(GRID_SIZE):
                color_val = int(self.grid[r, c] * 255)
                color = (color_val, color_val, color_val)
                rect = (DRAW_OFFSET_X + c * CELL_SIZE, 
                        DRAW_OFFSET_Y + r * CELL_SIZE, 
                        CELL_SIZE, CELL_SIZE)
                if self.grid[r, c] > 0.5:
                    pygame.draw.rect(self.screen, color, rect)
                pygame.draw.rect(self.screen, (50, 50, 50), rect, 1)

    def draw_info(self):
        inst_lines = [
            "Left Click: Draw",
            "Right Click: Erase",
            "Key 'C': Clear",
            "Key 'Space': Predict",
            "Key 'L/R': Save Img txt",
            "Key 'E': EXPORT TO FOLDER" 
        ]
        
        for i, line in enumerate(inst_lines):
            text = self.font.render(line, True, (200, 200, 200))
            self.screen.blit(text, (DRAW_OFFSET_X, DRAW_OFFSET_Y + GRID_SIZE * CELL_SIZE + 20 + (i*25)))

        res_x = DRAW_OFFSET_X + GRID_SIZE * CELL_SIZE + 50
        head = self.font.render("PREDICTION:", True, (0, 255, 0))
        self.screen.blit(head, (res_x, DRAW_OFFSET_Y))
        
        # Make the prediction text fit better if it is a long path
        if "EXPORTED" in self.prediction_text or "Saved" in self.prediction_text:
             main_pred = self.font.render(self.prediction_text, True, (0, 255, 255))
        else:
             main_pred = self.font_big.render(self.prediction_text, True, (0, 255, 255))
             
        self.screen.blit(main_pred, (res_x, DRAW_OFFSET_Y + 30))
        
        if self.scores:
            y_off = 100
            label = self.font.render("Raw Integer Scores:", True, (150, 150, 150))
            self.screen.blit(label, (res_x, DRAW_OFFSET_Y + 80))
            for cls_name, score in self.scores:
                s_text = self.font.render(f"{cls_name}: {int(score)}", True, (255, 255, 255))
                self.screen.blit(s_text, (res_x, DRAW_OFFSET_Y + y_off))
                y_off += 30

if __name__ == "__main__":
    app = DrawApp()
    app.run()