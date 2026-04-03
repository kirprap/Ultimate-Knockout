local tr = require(game:GetService("ReplicatedStorage").Packages.Trove)
local _trove = tr.new()

type kit = {
	speed: number,
	power: number,
	stamina: number,
    defense: number,
}

export type data = { -- will be used in datastore later
    coins:number,
    wins:number,
    kit:string
}

local kitsEnum: { [string]: kit } = { --this enum is used to identify kits, values maybe exagerrated
    outboxer = {
        speed = 50,
        power = 15,
        stamina = 35,
        defense = 45,
    },

    pressure = {
        speed = 30,
        power = 40,
        stamina = 40,
        defense = 20,
    },

    slugger = {
        speed = 20,
        power = 55,
        stamina = 25,
        defense = 15,
    },

    swarmer = {
        speed = 45,
        power = 30,
        stamina = 30,
        defense = 20,
    },

    boxer_puncher = {
        speed = 35,
        power = 35,
        stamina = 30,
        defense = 35,
    },

    counter = {
        speed = 40,
        power = 30,
        stamina = 30,
        defense = 45,
    },

    brawler = {
        speed = 25,
        power = 40,
        stamina = 35,
        defense = 15,
    }
}

return {
	kitsEnum = kitsEnum,
}
