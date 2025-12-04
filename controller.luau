--[[
Snaphu-Dev
Car controller; pure client.
Features a car simulation based on modelling constraints alone.
Contact me @snaphu for troubleshooting or bug reports.
]]

--init 7-36
task.wait(1)
local connection = nil
local monitorConnection = nil
local speedConnection = nil
local isHandbrakeEngaged = false
local seatPart = nil
local handbrakeWelds = {}

local rs = game:GetService("RunService")
local uis = game:GetService("UserInputService")
local character = script.Parent

local MotorBackLeft = game.Workspace.RWD.MotorBL
local MotorFrontLeft = game.Workspace.RWD.MotorFL
local MotorFrontRight = game.Workspace.RWD.MotorFR
local MotorBackRight = game.Workspace.RWD.MotorBR
local ServoLeft = game.Workspace.RWD.ServoBL
local ServoRight = game.Workspace.RWD.ServoBR
local Wheel = game.Workspace.RWD.WheelBL
local Wheel1 = game.Workspace.RWD.WheelBR
local Wheel2 = game.Workspace.RWD.WheelFL
local Wheel3 = game.Workspace.RWD.WheelFR
local SusBL = game.Workspace.RWD.SuspensionBL.SpringConstraint
local SusBR = game.Workspace.RWD.SuspensionBR.SpringConstraint
local SusFL = game.Workspace.RWD.SuspensionFL.SpringConstraint
local SusFR = game.Workspace.RWD.SuspensionFR.SpringConstraint

local defaultFriction = Wheel.CustomPhysicalProperties and Wheel.CustomPhysicalProperties.Friction or 2
local lowFriction = 2/3
--[[
This is what actually moves the car; imagine how it works: bend your elbows and point your fists forward, pointing up, as if you are holding two firearms or something idk.
Now point them in different directions while keeping your elbows glued to your sides.
That's basically how these work, but we lack a gear that unscrews itself to angle itself a little less further than the lead for a turn. (Lead meaning left wheel is the lead in a left turn and vice versa for the right wheel and going right.)
Now how does an actual car work? Similar to this, but theres a gearwell that allows for a differential between orientation angles. You can look up a diagram if you need something more institutionalized. 
]]
local ServoLeftLock = ServoLeft.Control
local ServoRightLock = ServoRight.Control
local ServoLeftController1 = ServoLeft.ServoBL1
local ServoRightController1 = ServoRight.ServoBR1
local MotorBackLeftController = MotorBackLeft.BL
local MotorBackRightController = MotorBackRight.BR
--local MotorFrontLeftController = MotorFrontLeft.FL
--local MotorFrontRightController = MotorFrontRight.FR
-- so why is previous commented out? well if you wanna do awd obviously.

local function lerp(current, target, alpha)
    return current + (target - current) * alpha
end

character.Humanoid.Seated:Connect(function(active, seat)
    if connection then connection:Disconnect() end
    if monitorConnection then monitorConnection:Disconnect() end
    if speedConnection then speedConnection:Disconnect() end

    seatPart = seat

    if seatPart == nil then
        MotorBackLeftController.MotorMaxTorque = 0
        MotorBackRightController.MotorMaxTorque = 0
        MotorBackLeftController.AngularVelocity = 0
        MotorBackRightController.AngularVelocity = 0

        seatPart = nil
        return
    end
    if seatPart.Name ~= "Chassis" then
        seatPart = nil
        return
    end

    local maxAngularVelocity = seatPart.MaxSpeed / (Wheel.Size.Y / 2)
    local maxSteeringAngle = 45
    local steeringSpeed = 60

    speedConnection = rs.Heartbeat:Connect(function(deltaTime)
        local currentThrottle = seatPart.ThrottleFloat
        local targetAngularVelocity = math.sign(currentThrottle) * maxAngularVelocity

        local torque = math.abs(currentThrottle) * seatPart.Torque
        if torque == 0 then torque = 2000 end

        if not isHandbrakeEngaged then
            MotorBackLeftController.MotorMaxTorque = torque
            MotorBackRightController.MotorMaxTorque = torque

                MotorBackLeftController.AngularVelocity = lerp(MotorBackLeftController.AngularVelocity, targetAngularVelocity, 0.1)
                MotorBackRightController.AngularVelocity = lerp(MotorBackRightController.AngularVelocity, targetAngularVelocity, 0.1)
        end
    end)

    connection = seatPart.Changed:Connect(function(property)
        if property == "SteerFloat" then
            local steerValue = seatPart.SteerFloat
            local targetAngle = steerValue * maxSteeringAngle

            if math.abs(steerValue) < 0.01 then
                ServoLeftController1.TargetAngle = 0
                ServoRightController1.TargetAngle = 0

                ServoLeftLock.Enabled = false
                ServoRightLock.Enabled = false

                if not monitorConnection then
                    monitorConnection = rs.Heartbeat:Connect(function()
                        if math.abs(ServoLeftController1.CurrentAngle) < 0.5 and math.abs(ServoRightController1.CurrentAngle) < 0.5 then
                            ServoLeftLock.Enabled = true
                            ServoRightLock.Enabled = true
                            monitorConnection:Disconnect()
                            monitorConnection = nil
                        end
                    end)
                end
            else
                ServoLeftLock.Enabled = false
                ServoRightLock.Enabled = false
                ServoLeftController1.TargetAngle = ServoLeftController1.TargetAngle + (targetAngle - ServoLeftController1.TargetAngle) * steeringSpeed * 0.1
                ServoRightController1.TargetAngle = ServoRightController1.TargetAngle + (targetAngle - ServoRightController1.TargetAngle) * steeringSpeed * 0.1

                if monitorConnection then
                    monitorConnection:Disconnect()
                    monitorConnection = nil
                end
            end
        end
    end)
end)
