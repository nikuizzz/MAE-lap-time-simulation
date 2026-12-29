% Builds the simulation car from the setup values.
% Many of the studies on F1 cars directly use the downforce and drag of the whole car
% without giving separate values for the rear wing, the front wing and the body.
% 
% To get the share of downforce that the wing and the body actually give (the front wing will be added
% later with the bycicle model, subject to time) we use the WING_LIFT_SHARE and WING_DRAG_SHARE ratios
% coming from the "Aerodynamic Simulation of a 2017 F1 Car with Open-Source CFD Code" 
% (https://www.davidpublisher.com/Public/uploads/Contribute/5b88eb315a456.pdf)
%
% CAR_CLA and CAR_CDA come from the TUMFTM simulation F1_Shanghai.ini
% https://github.com/TUMFTM/laptime-simulation/blob/master/laptimesim/input/vehicles/F1_Shanghai.ini
%
% The three levels (wingDownforceLevel, bodyDownforceLevel, bodyDragLevel) are in % of the base car (100 = base car).
function vehicle = buildSimulationVehicle(mass, power, mu, fuelLoad, wingDownforceLevel, bodyDownforceLevel, bodyDragLevel)
    arguments
        mass                                                 % car and driver, without fuel (kg)
        power                                                % kW
        mu                                                   % tyre friction coefficient (-)
        fuelLoad = PointMassVehicle.MIN_FUEL_LOAD            % kg
        wingDownforceLevel = 100                             % downforce of the rear wing (%), its drag follows
        bodyDownforceLevel = 100                             % downforce of the rest of the car (%)
        bodyDragLevel = 100                                  % drag of the rest of the car (%)
    end

    assert(wingDownforceLevel >= 0, "The wing level is a % and cannot be negative");
    assert(bodyDownforceLevel >= 0, "The body downforce level is a % and cannot be negative");
    assert(bodyDragLevel >= 0, "The body drag level is a % and cannot be negative");

    BASE_CAR_CLA = -4.88;             % downforce of the whole car, C_l * A (m^2), negative = downforce
    BASE_CAR_CDA = 1.56;              % drag of the whole car, C_d * A (m^2)
    WING_LIFT_SHARE = 0.275;      % part of the downforce made by the rear wing
    WING_DRAG_SHARE = 0.203;      % part of the drag made by the rear wing
    DRIVETRAIN_EFFICIENCY = 0.96;

    % CAR_CLA and CAR_CDA already take in count the lift / drag area,
    % so we set ours to 1 m^2
    REFERENCE_AREA = 1;

    % Rear wing of the base car
    baseWingClA = WING_LIFT_SHARE * BASE_CAR_CLA;
    baseWingCdA = WING_DRAG_SHARE * BASE_CAR_CDA;

    % The drag of a wing grows with the square of its downforce
    % (CdA = k * ClA^2), so half the wing makes a quarter of the drag.
    level = wingDownforceLevel / 100;
    wingClA = level * baseWingClA;
    wingCdA = level^2 * baseWingCdA;

    % Body = everything except the rear wing
    bodyClA = (BASE_CAR_CLA - baseWingClA) * bodyDownforceLevel / 100;
    bodyCdA = (BASE_CAR_CDA - baseWingCdA) * bodyDragLevel / 100;

    body = AerodynamicSurface(bodyClA, bodyCdA, REFERENCE_AREA);
    wing = AerodynamicSurface(wingClA, wingCdA, REFERENCE_AREA);

    vehicle = PointMassVehicle(mass, body, wing, mu, power, DRIVETRAIN_EFFICIENCY, fuelLoad); 
end
