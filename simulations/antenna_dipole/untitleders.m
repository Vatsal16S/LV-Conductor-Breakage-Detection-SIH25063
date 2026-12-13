clc; clear; close all;

% Frequencies to design (Hz)
freqs = [600e6, 700e6, 800e6, 900e6];
c = 3e8;         % Speed of light (m/s)
Z0 = 50;         % Reference impedance (Ohm)
Rr = 73;         % Resonant resistance (Ohm)
Q = 15;          % Quality factor (for bandwidth modeling)

for f0 = freqs
    lambda = c / f0;    % Wavelength
    L = lambda/2;       % Half-wave dipole length
    
    fprintf('Design for %.0f MHz: Dipole length = %.4f m\n', f0/1e6, L);
    
    % --- Geometry Plot ---
    figure;
    plot([0 0],[0 L/2],'r','LineWidth',3); hold on;
    plot([0 0],[0 -L/2],'b','LineWidth',3);
    title(sprintf('Dipole Geometry at %.0f MHz (Length %.2f cm)', f0/1e6, L*100));
    xlabel('X-axis (m)'); ylabel('Z-axis (m)');
    axis equal; grid on;
    
    % --- Radiation Pattern (2D) ---
    theta = linspace(0,pi,360);
    E = cos((pi/2)*cos(theta))./sin(theta);
    E = abs(E)/max(abs(E)); % Normalize
    figure;
    polarplot(theta,E,'LineWidth',2);
    title(sprintf('2D Radiation Pattern at %.0f MHz', f0/1e6));
    
    % --- Radiation Pattern (3D Approx) ---
    [phi,theta3D] = meshgrid(linspace(0,2*pi,100), linspace(0,pi,100));
    E3D = cos((pi/2)*cos(theta3D))./sin(theta3D);
    E3D = abs(E3D)/max(abs(E3D));
    X = E3D.*sin(theta3D).*cos(phi);
    Y = E3D.*sin(theta3D).*sin(phi);
    Z = E3D.*cos(theta3D);
    figure;
    surf(X,Y,Z,E3D,'EdgeColor','none'); 
    colormap jet; colorbar;
    title(sprintf('3D Radiation Pattern at %.0f MHz', f0/1e6));
    axis equal; grid on;
    
    % --- SWR and Reflection Coefficient ---
    f = linspace(0.5*f0,1.5*f0,500);
    Zin = Rr.*(1 + 1j*Q.*(f/f0 - f0./f));
    Gamma = (Zin - Z0)./(Zin + Z0);
    SWR = (1+abs(Gamma))./(1-abs(Gamma));
    
    % Reflection Coefficient Plot
    figure;
    plot(f/1e6, abs(Gamma),'LineWidth',2);
    xlabel('Frequency (MHz)'); ylabel('|Γ|');
    title(sprintf('Reflection Coefficient vs Frequency at %.0f MHz', f0/1e6));
    grid on;
    
    % SWR Plot
    figure;
    plot(f/1e6, SWR,'LineWidth',2);
    xlabel('Frequency (MHz)'); ylabel('SWR');
    title(sprintf('SWR vs Frequency at %.0f MHz', f0/1e6));
    ylim([1 5]); grid on;
end
