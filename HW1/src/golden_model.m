%% gen_alu_vectors.m -- directed + constrained-random, with diagnostics
clear; clc; rng(42);

ops_used = 0:4;
N_RANDOM = 88600;

fprintf('=== Building stimulus ===\n');

% ---------- category 1: exhaustive small sweep -----------------------
lo = 0:31;
[Ag,Bg] = meshgrid(lo,lo);
S1.A  = repmat(uint16(Ag(:)), numel(ops_used), 1);
S1.B  = repmat(uint16(Bg(:)), numel(ops_used), 1);
S1.op = repelem(uint8(ops_used).', numel(Ag), 1);
n1 = numel(S1.A);
fprintf('  %-28s : %7d vectors\n', 'exhaustive small sweep', n1);
if n1 == 0, warning('Category "exhaustive small sweep" produced 0 vectors'); end

% ---------- category 2: directed corner matrix -----------------------
corners = uint16([0x0000 0x0001 0x0002 0x0003 0x7FFE 0x7FFF 0x8000 0x8001 ...
                  0xFFFC 0xFFFD 0xFFFE 0xFFFF 0xAAAA 0x5555 0x00FF 0x0100]);
[Ac,Bc] = meshgrid(corners, corners);
S2.A  = repmat(uint16(Ac(:)), numel(ops_used), 1);
S2.B  = repmat(uint16(Bc(:)), numel(ops_used), 1);
S2.op = repelem(uint8(ops_used).', numel(Ac), 1);
n2 = numel(S2.A);
fprintf('  %-28s : %7d vectors\n', 'directed corner matrix', n2);
if n2 == 0, warning('Category "directed corner matrix" produced 0 vectors'); end

% ---------- category 3: relation-directed ----------------------------
Nr     = 200;
A0     = uint16(randi([0 65535], Nr, 1));
Aminus = uint16(mod(double(A0) - 1, 65536));   % wraps 0 -> 0xFFFF
Aplus  = uint16(mod(double(A0) + 1, 65536));   % wraps 0xFFFF -> 0
negA0  = uint16(mod(-double(A0), 65536));      % two's-complement -A
pairs = [ A0,   A0;                             % A == B
          A0,   Aminus;                         % B = A-1  (borrow boundary)
          A0,   Aplus;                          % B = A+1  (carry boundary)
          A0,   negA0;                          % B = -A   (ADD -> 0)
          A0,   bitcmp(A0) ];                   % B = ~A   (XNOR -> 0)
S3.A  = repmat(uint16(pairs(:,1)), numel(ops_used), 1);
S3.B  = repmat(uint16(pairs(:,2)), numel(ops_used), 1);
S3.op = repelem(uint8(ops_used).', size(pairs,1), 1);
n3 = numel(S3.A);
fprintf('  %-28s : %7d vectors\n', 'relation-directed', n3);
if n3 == 0, warning('Category "relation-directed" produced 0 vectors'); end

% ---------- category 4: bulk random ----------------------------------
S4.A  = uint16(randi([0 65535], N_RANDOM, 1));
S4.B  = uint16(randi([0 65535], N_RANDOM, 1));
S4.op = uint8 (randi([0 7],     N_RANDOM, 1));
n4 = numel(S4.A);
fprintf('  %-28s : %7d vectors\n', 'bulk random', n4);
if n4 == 0, warning('Category "bulk random" produced 0 vectors'); end

A  = [S1.A;  S2.A;  S3.A;  S4.A ];
B  = [S1.B;  S2.B;  S3.B;  S4.B ];
op = [S1.op; S2.op; S3.op; S4.op];
N  = numel(A);

fprintf('\n  %-28s : %7d vectors\n', 'TOTAL', N);
if N == 0
    error('gen_alu_vectors:empty', ...
          'Diagnostic: 0 test cases were generated. Aborting before writing files.');
end
if N < 100
    warning('Only %d vectors generated — is that intentional?', N);
end

% =====================================================================
%  Golden model
% =====================================================================
X    = zeros(N,1,'uint16');
Z    = zeros(N,1,'uint8');
cout = zeros(N,1,'uint8');

for i = 1:N
    a = uint32(A(i));  b = uint32(B(i));
    switch op(i)
        case 0                                    % ADD
            s = a + b;
            X(i)    = uint16(mod(s, 65536));
            cout(i) = uint8(s >= 65536);
        case 1                                    % SUB (cout = borrow)
            d = int32(a) - int32(b);
            if d < 0
                X(i) = uint16(d + 65536);  cout(i) = 1;
            else
                X(i) = uint16(d);          cout(i) = 0;
            end
        case 2                                    % NOR
            X(i) = bitcmp(bitor (A(i), B(i)));
        case 3                                    % NAND
            X(i) = bitcmp(bitand(A(i), B(i)));
        case 4                                    % XNOR
            X(i) = bitcmp(bitxor(A(i), B(i)));
        otherwise                                 % default -> X=0, cout=0
            X(i) = uint16(0);  cout(i) = 0;
    end
    Z(i) = uint8(X(i) == 0);
end

% =====================================================================
%  Write files
% =====================================================================
fid = fopen('inputs.txt','w');
assert(fid > 0, 'Could not open inputs.txt for writing');
fprintf(fid,'%04X %04X %d\n',[double(A),double(B),double(op)].');
fclose(fid);

fid = fopen('output.txt','w');
assert(fid > 0, 'Could not open output.txt for writing');
fprintf(fid,'%04X %d %d\n',[double(X),double(Z),double(cout)].');
fclose(fid);

fprintf('\n=== Wrote %d vectors to inputs.txt / output.txt ===\n', N);

% =====================================================================
%  Coverage report
% =====================================================================
fprintf('\n--- Per-opcode coverage ---\n');
for o = 0:7
    m = op == o;
    if any(m)
        fprintf('  op=%d : %6d vectors   Z=1: %5d   cout=1: %5d\n', ...
            o, sum(m), sum(Z(m)==1), sum(cout(m)==1));
    else
        fprintf('  op=%d : %6d vectors   <-- WARNING: opcode never exercised\n', o, 0);
    end
end

fprintf('\n--- Edge-case hit counts ---\n');
fprintf('  A == 0                          : %5d\n', sum(A==0));
fprintf('  B == 0                          : %5d\n', sum(B==0));
fprintf('  A+B == 0 (input cond, all ops)  : %5d\n', ...
        sum(mod(double(A)+double(B), 65536) == 0));

% ---- opcode-specific, must equal the corresponding op=k Z=1 rows ----
fprintf('  A == B    & op==1 (SUB  ->0)    : %5d\n', sum(A==B & op==1));
fprintf('  A+B == 0  & op==0 (ADD  ->0)    : %5d\n', ...
        sum(mod(double(A)+double(B), 65536) == 0 & op==0));
fprintf('  A == ~B   & op==4 (XNOR ->0)    : %5d\n', sum(A==bitcmp(B) & op==4));
fprintf('  A&B == 0xFFFF & op==3 (NAND->0) : %5d\n', ...
        sum((bitand(A,B) == uint16(65535)) & op==3));

fprintf('\n  Z=1 on real ops (0..4)    : %5d\n', sum(Z==1 & op<=4));
fprintf('  Z=1 on default ops (5..7) : %5d\n', sum(Z==1 & op>4));

% ---- cross-consistency self-check -----------------------------------
ok = true;
ok = ok && (sum(Z==1 & op==1) == sum(A==B & op==1));
ok = ok && (sum(Z==1 & op==0) == sum(mod(double(A)+double(B),65536)==0 & op==0));
ok = ok && (sum(Z==1 & op==4) == sum(A==bitcmp(B) & op==4));
ok = ok && (sum(Z==1 & op==3) == sum((bitand(A,B)==uint16(65535)) & op==3));
if ok
    fprintf('\n  [OK] edge-case counters match per-opcode Z=1 counts\n');
else
    warning('Diagnostic inconsistency: edge-case counters do not match per-op Z=1');
end

fprintf('\n=== DIAGNOSTIC: generated %d test cases ===\n', N);