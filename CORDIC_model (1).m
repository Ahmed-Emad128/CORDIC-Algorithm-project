function CORDIC_model() 
    % =====================================================
    %      MATLAB CORDIC Reference Model (Modified Ver.)
    % =====================================================
    
    disp('>>> Running MATLAB CORDIC Reference Model <<<'); 
    
    % === Define Test Cases (in degrees) ===
    special_angles   = [0, 90, 180, 270, 360]; 
    overflow_angles  = [450, -120]; 
    boundary_angles  = [720, -360]; 
    rand_pos_angles  = [30,37,45,60,102,120,135,150,190,210,225, ...
                        250,300,315,340,40.6,100.3,220.4,350.7]; 
    rand_neg_angles  = [-30,-37,-45,-60,-102,-120,-135,-150, ...
                        -190,-210,-225,-250,-300,-315,-340, ...
                        -40.6,-100.3,-220.4,-350.7]; 
    
    % Merge everything into one vector
    all_angles = [special_angles, overflow_angles, ...
                  boundary_angles, rand_pos_angles, rand_neg_angles]; 
    
    % === Prepare Output File ===
    output_file = 'CORDIC_results.txt'; 
    fid = fopen(output_file, 'w'); 
    if fid == -1
        warning('Could not open output file. Writing to Documents instead...');
        if ispc
            default_dir = fullfile(getenv('USERPROFILE'),'Documents');
        else
            default_dir = fullfile(getenv('HOME'),'Documents');
        end
        output_file = fullfile(default_dir,'CORDIC_results.txt');
        fid = fopen(output_file,'w');
    end
    
    if fid ~= -1
        fprintf('Results will be saved in: %s\n', output_file);
    end
    
    % === Run Tests ===
    categories = { ...
        'Corner Cases', special_angles; ...
        'Overflow / Underflow', overflow_angles; ...
        'Boundary Conditions', boundary_angles; ...
        'Random Positive', rand_pos_angles; ...
        'Random Negative', rand_neg_angles ...
    };
    
    for c = 1:size(categories,1)
        fprintf('\n[%s]\n', categories{c,1});
        fprintf(' Angle |   Sine(Real)   Cosine(Real)   |   Sine(Hex)   Cosine(Hex)\n');
        fprintf('------------------------------------------------------------------\n');
        
        angles = categories{c,2};
        for k = 1:length(angles)
            ang = angles(k);
            [sine, cosine, s_real, c_real, s_hex, c_hex] = process_angle(ang);
            
            % Print nicely on screen
            fprintf(' %6.1f |  %+10.6f   %+10.6f  |   %6s      %6s\n', ...
                    ang, s_real, c_real, s_hex, c_hex);
            
            % Save simplified results to file
            fprintf(fid, '%.4f,%.4f  %% angle=%.2f deg\n', s_real, c_real, ang);
        end
    end
    
    if fid ~= -1
        fclose(fid);
    end
end

% -----------------------------------------------------
% Helper Functions
% -----------------------------------------------------
function [sine, cosine, sine_real, cosine_real, sine_hex, cosine_hex] = process_angle(angle_deg)
    [sine, cosine] = cordic_algorithm(angle_deg); 
    
    % Normalize to floating point
    sine_real   = double(sine)   / 32768; 
    cosine_real = double(cosine) / 32768; 
    
    % Convert to hex representation
    sine_hex   = dec2hex(typecast(sine,   'uint16'), 4); 
    cosine_hex = dec2hex(typecast(cosine, 'uint16'), 4); 
end

function [sine, cosine] = cordic_algorithm(angle_deg) 
    % Constants
    Q5_27_SCALE = 2^27; 
    PI      = int32(hex2dec('1921FB54'));    
    PI_2    = int32(hex2dec('0C90FDAA'));    
    TWO_PI  = int32(hex2dec('3243F6A9'));    
    Kfactor = int16(hex2dec('4DBA'));       
    
    % Convert angle
    rad = deg2rad(angle_deg); 
    ang_in = int32(rad * Q5_27_SCALE); 
    
    % Normalize to [0,2π)
    if ang_in < 0
        ang_norm = ang_in + TWO_PI; 
    elseif ang_in >= TWO_PI
        ang_norm = ang_in - TWO_PI; 
    else
        ang_norm = ang_in; 
    end
    
    % Quadrant adjustment
    if ang_norm <= PI_2
        ang_cordic = ang_norm;  sin_neg = false; cos_neg = false;
    elseif ang_norm <= PI
        ang_cordic = PI - ang_norm; sin_neg = false; cos_neg = true;
    elseif ang_norm <= PI+PI_2
        ang_cordic = ang_norm - PI; sin_neg = true; cos_neg = true;
    else
        ang_cordic = TWO_PI - ang_norm; sin_neg = true; cos_neg = false;
    end
    
    % atan table (Q5.27)
    atan_table = int32([ ...
        hex2dec('06487ED5'), hex2dec('03B58CE1'), hex2dec('01F5B760'), ...
        hex2dec('00FEADD5'), hex2dec('007FD56F'), hex2dec('003FFAAB'), ...
        hex2dec('001FFF55'), hex2dec('000FFFEB'), hex2dec('0007FFFD'), ...
        hex2dec('00040000'), hex2dec('00020000'), hex2dec('00010000'), ...
        hex2dec('00008000'), hex2dec('00004000'), hex2dec('00002000'), ...
        hex2dec('00001000'), hex2dec('00000800'), hex2dec('00000400'), ...
        hex2dec('00000200'), hex2dec('00000100'), hex2dec('00000080'), ...
        hex2dec('00000040'), hex2dec('00000020'), hex2dec('00000010'), ...
        hex2dec('00000008'), hex2dec('00000004'), hex2dec('00000002'), ...
        hex2dec('00000001'), hex2dec('00000000'), hex2dec('00000000'), ...
        hex2dec('00000000'), hex2dec('00000000') ...
    ]);
    
    % Start values
    x0 = int32(Kfactor) * int32(32768);  
    y0 = int32(0); 
    z  = ang_cordic; 
    
    x = x0; y = y0;
    
    % Iterations
    for i = 1:32 
        if z < 0
            x_new = x + bitsra(y,i-1);
            y_new = y - bitsra(x,i-1);
            z     = z + atan_table(i);
        else
            x_new = x - bitsra(y,i-1);
            y_new = y + bitsra(x,i-1);
            z     = z - atan_table(i);
        end
        x = x_new; y = y_new;
    end
    
    % Back to Q1.15
    sine_temp   = int16(bitsra(y,15));
    cosine_temp = int16(bitsra(x,15));
    
    % Apply signs
    sine   = ternary(sin_neg, -sine_temp, sine_temp);
    cosine = ternary(cos_neg, -cosine_temp, cosine_temp);
end

function out = ternary(cond, a, b)
    if cond, out = a; else, out = b; end
end
