//
//  Pokemon.swift
//  Dex
//
//  Created by KurianThomas on 25/08/26.
//
//

 import Foundation
 import SwiftData
 import SwiftUI
 
@Model
class Pokemon : Decodable{
    
    
    var attack: Int
    var defense: Int
    var favorite: Bool = false
    var hp: Int
    @Attribute(.unique) var id: Int
    var name: String
    var shiny: Data?
    var shinyURL: URL
    var specialAttack: Int
    var specialDefense: Int
    var speed: Int
    var sprite: Data?
    var spriteURL: URL
    var types: [String]
    
    enum CodingKeys: CodingKey {
        case id
        case name
        case types
        case stats
        case sprites
        
        enum TypeDictionaryKeys: CodingKey{
            case type
            
            enum TypeKeys: CodingKey{
                case name
            }
        }
        
        enum StatDictionaryKeys: CodingKey{
            case baseStat
        }
        
        enum SpritesKeys: String,CodingKey{
            case spriteURL = "frontDefault"
            case shinyURL  = "frontShiny"
        }
        
        
    }
    
    required init(from decoder: any Decoder) throws {
        
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(Int.self, forKey: .id)
        
        name = try container.decode(String.self, forKey: .name)
        
        var decodedTypes : [String] = []
        var typesContainer = try container.nestedUnkeyedContainer(forKey: .types)
        
        while !typesContainer.isAtEnd{
            //Decode the Types
            
            let typesDictionaryContainer = try
            typesContainer.nestedContainer(keyedBy: CodingKeys.TypeDictionaryKeys.self)
            
            let typeContainer = try typesDictionaryContainer.nestedContainer(keyedBy: CodingKeys.TypeDictionaryKeys.TypeKeys.self, forKey: .type)
            
            let type = try typeContainer.decode(String.self, forKey: .name)
            decodedTypes.append(type)
        }
        
        // to change the tpe when 2 tpes are there( whre noraml is the 1st on)
        if decodedTypes.count == 2 && decodedTypes[0] == "normal" {
            decodedTypes.swapAt(0, 1)
        }
        
        types = decodedTypes
        
        var decodedStats: [Int] = []
        var statsContainer = try container.nestedUnkeyedContainer(forKey: .stats)
        while !statsContainer.isAtEnd {
            
            let statsDictionaryCointainer = try statsContainer.nestedContainer(keyedBy: CodingKeys.StatDictionaryKeys.self)
            
            let stat = try statsDictionaryCointainer.decode(Int.self, forKey: .baseStat)
            decodedStats.append(stat)
        }
        
        hp = decodedStats[0]
        attack = decodedStats[1]
        defense = decodedStats[2]
        specialAttack = decodedStats[3]
        specialDefense = decodedStats[4]
        speed = decodedStats[5]
        
        let spriteContainer = try container.nestedContainer(keyedBy: CodingKeys.SpritesKeys.self, forKey: .sprites)
        spriteURL = try spriteContainer.decode(URL.self, forKey: .spriteURL)
        shinyURL = try spriteContainer.decode(URL.self, forKey: .shinyURL)
    }
    
    @MainActor
    var spriteImage:Image{
        if let data = sprite, let image = UIImage(data: data){
            Image(uiImage: image)
        } else{
            Image(.bulbasaur)
        }
    }
    
    @MainActor
    var shinyImage:Image{
        if let data = shiny, let image = UIImage(data: data){
            Image(uiImage: image)
        } else{
            Image(.shinybulbasaur)
        }
    }
    
    
    @MainActor
    var background:ImageResource{
        switch types[0]{
        case "rock", "ground", "steel", "fighting", "ghost", "dark", "psychic" :
                .rockgroundsteelfightingghostdarkpsychic
        case "fire", "dragon" :
                .firedragon
        case "flying", "bug":
                .flyingbug
        case "ice" :
                .ice
        case "water" :
                .water
        default:
                .normalgrasselectricpoisonfairy
        }
    }
    
    @MainActor
    var typeColor: Color{
        Color(types[0].capitalized)
    }
    
    var stats :[Stat]{
        [
            Stat(id: 1, name: "HP", value: hp),
            Stat(id: 2, name: "Attack", value: attack),
            Stat(id: 3, name: "Defense", value: defense),
            Stat(id: 4, name: "Special Attack", value: specialAttack),
            Stat(id: 5, name: "Special Defense", value: specialDefense),
            Stat(id: 6, name: "Speed", value: speed)
        ]
    }
    
    var highestStat: Stat{
        stats.max { $0.value < $1.value }!
    }
    
    struct Stat: Identifiable{
        let id: Int
        let name: String
        let value: Int
    }

    
}
