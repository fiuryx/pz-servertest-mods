-- Fire Truck Water Tanks: registers fire department vehicles as water tankers
-- in AM General Tanker Functionality (the registry table is local, so its
-- public lookup functions are wrapped).
local ok, R = pcall(require, "AMGeneralTankerRegistry")
if not ok or type(R) ~= "table" or R.AMGTFFireTrucks then return end
R.AMGTFFireTrucks = true

local function cfg(option)
	return {
		cargo_part_id = "AMGTFFire_WaterTank",
		cargo_area = "AMGTFFire_TankAccess",
		default_capacity = 250,
		fire_capacity_option = option,
		content_type = "Water",
		fluid_name = "Water",
		fill_container_text = "ContextMenu_AMGTF_FillWaterTankerFromContainer",
		drain_text = "ContextMenu_AMGTF_DrainWaterTanker",
		hydrant_fill_text = "ContextMenu_AMGTF_FillWaterTankerFromHydrant",
		hydrant_fill_need_hose_text = "ContextMenu_AMGTF_FillWaterTankerFromHydrantNeedHose",
		inside_radial_icon = "media/ui/vehicles/vehicle_water_hose.png",
	}
end

local FIRE = {
	["Base.PickUpTruckLightsFire"] = cfg("PickupTankCapacity"),
	["Base.PickUpVanLightsFire"] = cfg("VanTankCapacity"),
}

local origGet = R.get_vehicle_config
R.get_vehicle_config = function(v)
	local c = origGet(v)
	if c then return c end
	local name = type(v) == "string" and v or R.get_vehicle_script_name(v)
	return name and FIRE[name] or nil
end

local origBlack = R.is_blacklisted_vehicle_tank_item
if origBlack then
	R.is_blacklisted_vehicle_tank_item = function(item)
		if origBlack(item) then return true end
		local ft = item and item.getFullType and item:getFullType() or nil
		return ft == "Base.AMGTFFireWaterTank_2"
	end
end

-- Capacity from our own sandbox options (not added to the base mod's
-- iterator, whose sandbox patch clamps tanks to at least 500 L).
local function applyCapacity()
	local manager = ScriptManager and ScriptManager.instance
	local opts = SandboxVars and SandboxVars.AMGTFFireTrucks or {}
	for name, c in pairs(FIRE) do
		local cap = math.floor(tonumber(opts[c.fire_capacity_option]) or c.default_capacity)
		cap = math.max(50, math.min(2000, cap))
		local script = manager and manager:getVehicle(name) or nil
		if script then
			script:Load(script:getName(), string.format(
				"{ part %s { container { capacity = %d, } } }", c.cargo_part_id, cap))
		end
	end
end
Events.OnInitGlobalModData.Add(applyCapacity)
