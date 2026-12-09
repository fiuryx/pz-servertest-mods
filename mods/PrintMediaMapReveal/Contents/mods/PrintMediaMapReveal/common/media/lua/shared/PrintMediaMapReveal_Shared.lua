-- Print Media Map Reveal: reading a flier or a brochure marks the place it advertises on your map.
-- The game already has the places (PrintMediaDefinitions.MiscDetails), but only reveals them with a
-- hidden client option that does nothing on a dedicated server. Here the server reveals them for the
-- reader, so it is saved with the character, and old fliers you already read are revealed too.
require "PrintMedia/PrintMediaDefinitions"

PrintMediaMapReveal = PrintMediaMapReveal or {}
local PMMR = PrintMediaMapReveal

-- The game's flier and brochure ids, as the game stores them when you read one.
PMMR.IDS = {
    "Airport", "ArtGalleryofLouisville", "CardinalPlaza", "Coalfield", "ColdWarBunker", "CrossRoadsMall",
    "DarkwallowGuestHouse", "DinerInTheWoods", "FossoilField", "GrandOhioMall", "HavishamSuites",
    "IrvingtonSpeedway", "LSU", "Pondview", "QuillManor", "Sanatorium", "ScarletOakDistillery",
    "SleepEazzzeInn", "SunstarMotel", "WellingtonHeightsGolfClub", "WestMapleCountryClub", "Delilah", "A1Hay",
    "AMZSteel", "AlsAutoShop", "AmericanTire", "BeefChunk", "BensCabin", "BrandenburgFD", "BrooksLibrary",
    "BrottAuction", "CabinforRentDixie", "CarFixation", "CatonaHotTinGrill", "CircuitalHealing",
    "DragRacingTrack", "DuCaseApartments", "EPToolsLV", "EkronCollege", "ElveeArena", "FallasLakeChurch",
    "FarmersMarket", "FarmingAndRuralSupplyDoeValley", "FashionaBelle", "FiveAlarmChili", "Fossoil1",
    "Fossoil2", "Fossoil3", "Fossoil4", "Fossoil5", "Fossoil6", "Fossoil7", "Fossoil8",
    "FourthofJulyCelebrationDixieMobilePark", "GnomeSweetGnome", "GoldenSunset", "GreenesJobAdEkron",
    "GunsUnlimitedEchoCreek", "HighStreetApartments", "HitVidsJobAdMarchRidge", "HobbsandPerkinsHardware",
    "HouseforSale787", "HouseforSale799", "HouseforSale818", "HouseforSale845", "HouseforSale851",
    "HouseforSale855", "HouseforSale860", "HouseforSale867", "HouseforSale895", "HouseforSale903",
    "HouseforSale907", "HouseforSale912", "HouseforSale919", "HouseforSale922", "HouseforSale929",
    "HouseforSale930", "HouseforSale934", "HouseforSale943", "IrvingtonGunClub", "KnoxBankJobAdRosewood",
    "KnoxGunOwnersClubGetTogether", "KnoxPackKitchens", "LVFD", "LVPDHQ", "LeafhillHeights",
    "LectromaxManufacturingJobAd", "LennysCarRepair", "LouisvilleBruiser", "LoveDuet", "LowryCourt",
    "MadDansDen", "MailCarrierAdEkron", "MarchRidgeSchoolJobAd", "McCoyLoggingCorp", "MeadshireEstate",
    "MuldraughBakeSale", "MuldraughPD", "MusicFest93", "NailsAndNuts", "NolansUsedCars", "OldCGECorpBuilding",
    "OnyxDriveinTheater", "OvoFarms", "PileoCrepeJobAdCrossRoadsMall", "PizzaWhirledJobAdRosewood",
    "PremisesforLease863", "PremiseswithApartmentsforLeaselistingno891", "ReadyPrep", "RedOakApartments",
    "RiversideIndependenceDayPartyAllWelcome", "RiversidePD", "RosewoodFD", "RoxysRollerRink", "RustyRifle",
    "Sammies", "SpiffosHiringDixie", "SpiffosHiringLouisville", "SpiffosHiringWestPoint",
    "StuartandLogScrapyard", "SunsetPinesFuneralHome", "SureFitnessBoxingClub", "TacodelPancho",
    "TheSeaShanty", "TheWizardsKeep", "Twiggys", "UStoreItLouisville", "UStoreItMuldraugh",
    "UStoreItRiverside", "UpscaleMobility", "WPDIY", "WPTownHall", "YourLocalShelterBrandenburg",
}

local byLower
local function index()
    if byLower then return byLower end
    byLower = {}
    local defs = PrintMediaDefinitions and PrintMediaDefinitions.MiscDetails or {}
    for k, v in pairs(defs) do byLower[string.lower(k)] = v end
    return byLower
end

-- The squares a print media id points at: { {x1,y1,x2,y2}, ... } or nil.
function PMMR.areasOf(mediaID)
    if not mediaID then return nil end
    local defs = PrintMediaDefinitions and PrintMediaDefinitions.MiscDetails
    local d = defs and defs[mediaID] or index()[string.lower(tostring(mediaID))]
    if not d then return nil end
    local res = {}
    for i = 1, 5 do
        local loc = d["location" .. i]
        if not loc then break end
        for _, sq in ipairs(loc) do table.insert(res, sq) end
    end
    if #res == 0 then return nil end
    return res
end

-- Reveal the areas of a print media id on this character's map. Returns true if it had any.
function PMMR.reveal(character, mediaID)
    local areas = PMMR.areasOf(mediaID)
    if not areas or not character then return false end
    for _, sq in ipairs(areas) do
        if isServer() then
            WorldMapVisitedServer.getInstance():setKnownInSquares(character, sq.x1, sq.y1, sq.x2, sq.y2)
        else
            WorldMapVisited.getInstance():setKnownInSquares(sq.x1, sq.y1, sq.x2, sq.y2)
        end
    end
    return true
end

function PMMR.notify(character)
    if isServer() then
        sendServerCommand(character, "PrintMediaMapReveal", "revealed", {})
    elseif PMMR.showNote then
        PMMR.showNote(character)
    end
end

-- Reading finished (on the server in multiplayer, locally in single player).
require "TimedActions/ISReadABook"
local origComplete = ISReadABook.complete
function ISReadABook:complete()
    local id
    local ok = pcall(function()
        local item = self.item
        if item and item:hasModData() and item:getModData().printMedia then
            id = item:getModData().printMedia.id
        end
    end)
    local r = origComplete(self)
    if ok and id and not (isServer() and self.forceStopped) then
        local ok2, revealed = pcall(PMMR.reveal, self.character, id)
        if ok2 and revealed then PMMR.notify(self.character) end
    end
    return r
end
