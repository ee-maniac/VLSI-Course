%% seq_detect_tb.m
% Mealy FSM sequence detector for "01001" (with overlap).
%
% Generates:
%   input.txt        : 25,000 random bits (data stream)
%   valid_stream.txt : 25,000 bits, exactly 2% zeros (valid = 1 else 0)
%   output.txt       : Mealy output, forced to 0 on invalid cycles,
%                      state held on invalid cycles (matches Verilog)
%
% Verilog-equivalent behaviour:
%   if (valid)  -> take transition, out = (state == FOURTH_BIT && bit == 1)
%   else        -> next_state = state, out = 0

clear; clc;

%% ---------- 1. Self-test on the example (valid = all ones) ----------
example_in    = [0 1 0 0 1 0 0 1 1];
example_valid = ones(1, numel(example_in));
expected_out  = [0 0 0 0 1 0 0 1 0];

actual_out = run_fsm(example_in, example_valid);
if isequal(actual_out, expected_out)
    fprintf('[PASS] Self-test on "010010011" (valid=1 throughout)\n');
else
    fprintf('[FAIL] Self-test\n  Expected: %s\n  Got     : %s\n', ...
        sprintf('%d', expected_out), sprintf('%d', actual_out));
end

%% ---------- 2. Generate 25k random bits ----------
N = 25000;
rng(0);                             % reproducible; change/remove for fresh data
bits = randi([0 1], 1, N);

%% ---------- 3. Generate valid_stream: exactly 2% zeros ----------
n_invalid = round(0.02 * N);        % = 500 zeros
valid_stream = ones(1, N, 'uint8');
invalid_positions = randperm(N, n_invalid);
valid_stream(invalid_positions) = 0;

fprintf('valid_stream: %d zeros (%.2f%%), %d ones\n', ...
    n_invalid, 100 * n_invalid / N, N - n_invalid);

%% ---------- 4. Run through the FSM ----------
out = run_fsm(bits, valid_stream);

%% ---------- 5. Write files ----------
write_bitfile('input_stream.txt',        bits);
write_bitfile('valid_stream.txt', valid_stream);
write_bitfile('output_stream.txt',       out);

fprintf('Wrote input_stream.txt, valid_stream.txt, output_stream.txt (%d bits each)\n', N);

%% ---------- 6. Sanity check ----------
fprintf('Total detections: %d\n', sum(out));
fprintf('Detections on valid cycles only: %d\n', ...
    sum(out & logical(valid_stream)));

%% ======================================================================
%  Local functions
%  ======================================================================

function out = run_fsm(bits, valid_stream)
%RUN_FSM Simulate the Verilog seq_detect module (Mealy, with overlap).
%
%   State encoding matches Verilog localparams:
%     IDLE=0, FIRST_BIT=1, SECOND_BIT=2, THIRD_BIT=3, FOURTH_BIT=4
%
%   When valid(k) == 0:
%     - state holds
%     - out(k) = 0 (regardless of state / bit)

    IDLE       = 0;
    FIRST_BIT  = 1;
    SECOND_BIT = 2;
    THIRD_BIT  = 3;
    FOURTH_BIT = 4;

    N     = numel(bits);
    out   = zeros(1, N, 'uint8');
    state = IDLE;

    for k = 1:N
        b = bits(k);
        v = valid_stream(k);

        if v
            % --- Mealy output ---
            if (state == FOURTH_BIT) && (b == 1)
                out(k) = 1;
            else
                out(k) = 0;
            end

            % --- Next state ---
            switch state
                case IDLE
                    if b == 1, next = IDLE;       else next = FIRST_BIT;  end
                case FIRST_BIT
                    if b == 1, next = SECOND_BIT; else next = FIRST_BIT;  end
                case SECOND_BIT
                    if b == 1, next = IDLE;       else next = THIRD_BIT;  end
                case THIRD_BIT
                    if b == 1, next = SECOND_BIT; else next = FOURTH_BIT; end
                case FOURTH_BIT
                    if b == 1, next = SECOND_BIT; else next = FIRST_BIT;  end
                otherwise
                    next = IDLE;
            end

            state = next;
        else
            % invalid cycle: no transition, no output
            out(k) = 0;
            % state unchanged
        end
    end
end

function write_bitfile(fname, bits)
%WRITE_BITFILE Write a 0/1 vector as a single line of '0'/'1' chars.
    fid = fopen(fname, 'w');
    if fid < 0
        error('Could not open %s for writing.', fname);
    end
    fwrite(fid, char('0' + bits(:).'));
    fwrite(fid, sprintf('\n'));
    fclose(fid);
end