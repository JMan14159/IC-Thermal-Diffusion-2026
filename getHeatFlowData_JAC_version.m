function result=getHeatFlowData_JAC_version(pulsetime,lagTime,dataduration,ends,note)

% Set up the beginning constants
dataduration = dataduration + lagTime;
sample_rate = 100; % 100 Hz
NSAO = floor(pulsetime * sample_rate); % number of samples for analog output pulse
NSAI = floor(dataduration * sample_rate); % number of samples for analog input (samples during the WHOLE TIME it is running)

% Begin the dataAcquisition interface
d = daq("ni");

addinput(d, 'Dev3', 'ai0', 'Voltage') % voltage on bottom of heater
addinput(d, 'Dev3', 'ai1', 'Voltage') % V_0 at top of voltage divider (thermistor circuit)
addinput(d, 'Dev3', 'ai2', 'Voltage') % thermistor 1
addinput(d, 'Dev3', 'ai3', 'Voltage') % thermistor 2
addinput(d, 'Dev3', 'ai4', 'Voltage') % thermistor 3
addinput(d, 'Dev3', 'ai5', 'Voltage') % thermistor 4
addinput(d, 'Dev3', 'ai6', 'Voltage') % V_0 from top of heater circuit
addinput(d, 'Dev3', 'ai7', 'Voltage') % Voltage top known resistor
addinput(d, 'Dev3', 'ai8', 'Voltage') % Voltage top calibrated thermistor
addinput(d, 'Dev3', 'ai9', 'Voltage') % Voltage from other side of known resistor
addinput(d, 'Dev3', 'ai10', 'Voltage') % Voltage from other side of calibrated thermistor


d.Rate = sample_rate;

for k = 1:numel(d.Channels)
    d.Channels(k).TerminalConfig = "SingleEnded";
end



if NSAO > 0
    addoutput(d, 'Dev3', 'ao0', 'Voltage')
    outputData = zeros(NSAI, 1); % Create the column vector for the output data, initialized to zero
    startIndex = max(1, ceil(lagTime * sample_rate)); % Make sure the start index is at least 1
    pulseEndIndex = startIndex + NSAO; % Calculate the end index of the pulse
    outputData(startIndex:pulseEndIndex) = 5;
    [rawData, ~] = readwrite(d, outputData, OutputFormat="Matrix");
else
    [rawData, ~] = read(d, seconds(dataduration), OutputFormat="Matrix");
    startIndex = 1;
end

d.Channels

% Record the voltages for finding resistance of calibrated thermistor at beginning and end of data collection
endIndex = NSAI; % Calculate the end index for the data collection

V_known_resistor_start1 = rawData(startIndex, 8); % Voltage from top of resistor
V_known_resistor_start2 = rawData(startIndex, 10); % Voltage from bottom of resistor
V_known_resistor_end1 = rawData(endIndex, 8);
V_known_resistor_end2 = rawData(endIndex, 10);

V_known_resistor_start = V_known_resistor_start1 - V_known_resistor_start2; % Actual voltage across the resistor
V_known_resistor_end = V_known_resistor_end1 - V_known_resistor_end2;


V_calib_thermistor_start1 = rawData(startIndex, 9);
V_calib_thermistor_start2 = rawData(startIndex, 11);
V_calib_thermistor_end1 = rawData(endIndex, 9);
V_calib_thermistor_end2 = rawData(endIndex, 11);

V_calib_thermistor_start = V_calib_thermistor_start1 - V_calib_thermistor_start2; % Actual voltage across the calibrated thermistor
V_calib_thermistor_end = V_calib_thermistor_end1 - V_calib_thermistor_end2;



% Calculate the calibrated thermistor's reistance at start
R_calib_thermistor_start = V_calib_thermistor_start / V_known_resistor_start * 993.4; % Resistance of calibrated thermistor at start

% Calculate the calibrated thermistor's resistance at end
R_calib_thermistor_end = V_calib_thermistor_end / V_known_resistor_end * 993.4; % Resistance of calibrated thermistor at end

% Calculating temperature
a = 0.0033755692934735906;
b = -2.799385186275534;
c = 692.6654624819034;
cs = c - R_calib_thermistor_start;
ce = c - R_calib_thermistor_end;

Temp_start_roots = roots([a, b, cs]);
Temp_end_roots = roots([a, b, ce]);

Temp_start = Temp_start_roots(real(Temp_start_roots) >= 270 & real(Temp_start_roots) <= 330);
Temp_end = Temp_end_roots(real(Temp_end_roots) >= 270 & real(Temp_end_roots) <= 330);

Temp_start = real(Temp_start);
Temp_end = real(Temp_end);


t = ((1:NSAI) / sample_rate)';

result(:, 1) = t;  % times, in seconds
result(:, 2) = rawData(:, 1); % heater voltage data
result(:, 3) = rawData(:, 2); % thermometer input voltage
result(:, 4) = rawData(:, 3); % thermistor one
result(:, 5) = rawData(:, 4); % thermistor two
result(:, 6) = rawData(:, 5); % thermistor three
result(:, 7) = rawData(:, 6); % thermistor four
result(:, 8) = rawData(:, 7); % V_0 from top of heater circuit
result(:, 9) = rawData(:, 8); % Temporary to look at the measurements
result(:, 10) = rawData(:, 9); % Temp to look at measurements
result(:, 11) = rawData(:, 10); % Temp to look at measurements
result(:, 12) = rawData(:, 11); % Temp to look at measurements


%Save the data
path = "E:/ThermalDiffusion/";
file = strcat(path,num2str(lagTime),"_",num2str(pulsetime),"_",num2str(dataduration-lagTime),"_",ends,"_",num2str(Temp_start),"Ti_",num2str(Temp_end),"Tf_",note,"_",datestr(datetime('now'),'mmmm dd, yyyy HH-MM AM'),".csv");
writematrix(result,file);

disp('V_known_resistor_start')
disp(V_known_resistor_start)
disp('V_known_resistor_end')
disp(V_known_resistor_end)
disp('V_calib_thermistor_start')
disp(V_calib_thermistor_start)
disp('V_calib_thermistor_end')
disp(V_calib_thermistor_end)
disp('R_calib_thermistor_start')
disp(R_calib_thermistor_start)
disp('R_calib_thermistor_end')
disp(R_calib_thermistor_end)
disp('Temp_start')
disp(Temp_start)
disp('Temp_end')
disp(Temp_end)

