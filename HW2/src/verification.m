%% Step 5: Compare Verilog Simulation Outputs Against MATLAB Reference
clear; clc; close all;

W         = 24;          % Must match Verilog parameter W
OUT_WIDTH = W + 3;       % Signed Q3.W output width
sign_bit  = int64(2)^(OUT_WIDTH - 1);
wrap_mod  = int64(2)^OUT_WIDTH;

% Helper to read two's-complement hex file into signed int64 vector
read_signed_hex = @(fname) arrayfun(@(v) ...
    int64(v) - int64(v >= sign_bit) * wrap_mod, ...
    uint64(hex2dec(strtrim(readlines(fname, 'EmptyLineRule', 'skip')))));

matlab_int  = read_signed_hex('expected_out.mem');
verilog_int = read_signed_hex('verilog_out_W24N24.txt');

assert(length(matlab_int) == length(verilog_int), ...
       'Vector count mismatch: MATLAB=%d, Verilog=%d', ...
       length(matlab_int), length(verilog_int));

% Convert to radians
matlab_rad  = double(matlab_int)  / (2^W);
verilog_rad = double(verilog_int) / (2^W);
bit_diff    = verilog_int - matlab_int;

fprintf('Max Bit Difference (Verilog - MATLAB): %d LSBs\n', max(abs(bit_diff)));

figure('Name', 'Step 5: MATLAB vs Verilog RTL Verification');
subplot(2,1,1);
plot(matlab_rad, 'b-', 'LineWidth', 1.2); hold on;
plot(verilog_rad, 'r--', 'LineWidth', 1.2);
grid on;
legend('Fixed-Point MATLAB Model', 'Verilog RTL Simulation');
ylabel('Angle (rad)');
title(sprintf('Hardware vs. Reference Comparison (W = %d)', W));

subplot(2,1,2);
stem(double(bit_diff), 'k', 'MarkerSize', 3);
grid on;
ylabel('Difference (LSBs)');
xlabel('Test Vector Index');
title('Bit-Exact Error (Verilog - MATLAB)');