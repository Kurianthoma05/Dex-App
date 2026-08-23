import SwiftUI
import CoreData

struct ContentView: View {
    
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: []
    )
    private var all: FetchedResults<Pokemon>
    
    @FetchRequest(
        sortDescriptors: [
            NSSortDescriptor(
                keyPath: \Pokemon.id,
                ascending: true
            )
        ],
        animation: .default
    )
    private var pokedex: FetchedResults<Pokemon>
    
    @State private var searchText = ""
    @State private var filterByFavorites = false
    
    let fetcher = FetchService()
    
    private var dynamicPredicate: NSPredicate {
        var predicates: [NSPredicate] = []
        
        if !searchText.isEmpty {
            predicates.append(
                NSPredicate(
                    format: "name CONTAINS[c] %@",
                    searchText
                )
            )
        }
        
        if filterByFavorites {
            predicates.append(
                NSPredicate(
                    format: "favorite == %@",
                    NSNumber(value: true)
                )
            )
        }
        
        return NSCompoundPredicate(
            andPredicateWithSubpredicates: predicates
        )
    }
    
    var body: some View {
        
        if all.isEmpty {
            emptyState
        } else {
            pokedexList
        }
    }
    
    // MARK: - Empty State
    
    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Pokemon", image: .nopokemon)
        } description: {
            Text("There aren't any Pokemon yet.\nFetch some Pokemon to get started!")
        } actions: {
            Button(
                "Fetch Pokemon",
                systemImage: "antenna.radiowaves.left.and.right"
            ) {
                getPokemon(from: 1)
            }
            .buttonStyle(.borderedProminent)
        }
    }
    
    // MARK: - Pokedex List
    
    private var pokedexList: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(pokedex) { pokemon in
                        PokemonRow(pokemon: pokemon)
                            .swipeActions {
                                favoriteButton(for: pokemon)
                            }
                    }
                    
                    
                } footer: {
                    missingPokemonView
                }
            }
            .navigationTitle("Pokedex")
            .searchable(
                text: $searchText,
                prompt: "Find a Pokemon"
            )
            .autocorrectionDisabled()
            .onChange(of: searchText) {
                pokedex.nsPredicate = dynamicPredicate
            }
            .onChange(of: filterByFavorites) {
                pokedex.nsPredicate = dynamicPredicate
            }
            .navigationDestination(for: Pokemon.self) { pokemon in
                PokemonDetail()
                    .environmentObject(pokemon)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        filterByFavorites.toggle()
                    } label: {
                        Label(
                            "Filter by favorites",
                            systemImage: filterByFavorites
                            ? "star.fill"
                            : "star"
                        )
                    }
                    .tint(.yellow)
                }
            }
        }
    }
    
    // MARK: - Favorite Button
    
    private func favoriteButton(for pokemon: Pokemon) -> some View {
        Button(
            pokemon.favorite
            ? "Remove from favorites"
            : "Add to favorites",
            systemImage: "star"
        ) {
            pokemon.favorite.toggle()
            
            do {
                try viewContext.save()
            } catch {
                print(error)
            }
        }
        .tint(
            pokemon.favorite
            ? Color.gray
            : Color.yellow
        )
    }
    
    // MARK: - Missing Pokemon
    
    @ViewBuilder
    private var missingPokemonView: some View {
        if all.count < 151 {
            ContentUnavailableView {
                Label("Missing Pokemon", image: .nopokemon)
            } description: {
                Text(
                    "The fetch was interrupted.\nFetch the rest of the Pokemon!"
                )
            } actions: {
                Button(
                    "Fetch Pokemon",
                    systemImage: "antenna.radiowaves.left.and.right"
                ) {
                    getPokemon(from: pokedex.count + 1)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }
    
    // MARK: - Fetch Pokemon
    
    private func getPokemon(from id: Int) {
        Task {
            for i in id..<152 {
                do {
                    let fetchedPokemon = try await fetcher.fetchPokemon(i)
                    
                    let pokemon = Pokemon(context: viewContext)
                    
                    pokemon.id = fetchedPokemon.id
                    pokemon.name = fetchedPokemon.name
                    pokemon.types = fetchedPokemon.types
                    pokemon.hp = fetchedPokemon.hp
                    pokemon.attack = fetchedPokemon.attack
                    pokemon.defense = fetchedPokemon.defense
                    pokemon.specialAttack = fetchedPokemon.specialAttack
                    pokemon.specialDefense = fetchedPokemon.specialDefense
                    pokemon.speed = fetchedPokemon.speed
            pokemon.spriteURL = fetchedPokemon.spriteURL
            pokemon.shinyURL = fetchedPokemon.shinyURL
                    pokemon.favorite = false
                   
                    
                    try viewContext.save()
                    
                } catch {
                    print(error)
                }
            }
            storeSprites()
        }
    }
    
    private func storeSprites(){
        Task{
            
            do{
                for pokemon in all{
                pokemon.sprite = try await URLSession.shared.data(from: pokemon.spriteURL!).0
                    pokemon.shiny = try await URLSession.shared.data(from: pokemon.shinyURL!).0
                    
                    try viewContext.save()
                    
                print("Sprites Stored : \(pokemon.id) : \(pokemon.name!.capitalized)")
                }
            }catch{
                print(error)
            }
        }
    }
}


// MARK: - Pokemon Row

struct PokemonRow: View {
    
    let pokemon: Pokemon
    
    var body: some View {
        NavigationLink(value: pokemon) {
            
            HStack {
                if pokemon.sprite == nil{
                    AsyncImage(url: pokemon.spriteURL) { image in
                        image
                            .resizable()
                            .scaledToFit()
                    } placeholder: {
                        ProgressView()
                    }
                    .frame(width: 100, height: 100)
                } else{
                    pokemon.spriteImage
                        .resizable()
                        .scaledToFit()
                        .frame(width: 100, height: 100)
                }
                
                
                VStack(alignment: .leading, spacing: 8) {
                    
                    HStack {
                        Text(pokemon.name?.capitalized ?? "Unknown")
                            .fontWeight(.bold)
                        
                        if pokemon.favorite {
                            Image(systemName: "star.fill")
                                .foregroundStyle(.yellow)
                        }
                    }
                    
                    HStack {
                        ForEach(
                            pokemon.types ?? [],
                            id: \.self
                        ) { type in
                            Text(type.capitalized)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.black)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 5)
                                .background(
                                    typeColor(for: type)
                                )
                                .clipShape(.capsule)
                        }
                    }
                }
            }
        }
    }
    
    private func typeColor(for type: String) -> Color {
        switch type.lowercased() {
        case "grass":
            return .green
        case "poison":
            return .purple
        case "fire":
            return .red
        case "water":
            return .blue
        case "electric":
            return .yellow
        case "ice":
            return .cyan
        case "fighting":
            return .orange
        case "psychic":
            return .pink
        case "bug":
            return .mint
        case "rock":
            return .brown
        case "ghost":
            return .indigo
        case "dragon":
            return .teal
        case "dark":
            return .black
        case "fairy":
            return .pink
        case "ground":
            return .brown
        case "flying":
            return .blue
        case "steel":
            return .gray
        case "normal":
            return .gray
        default:
            return .gray
        }
    }
}


#Preview {
    ContentView()
        .environment(
            \.managedObjectContext,
             PersistenceController.preview.container.viewContext
        )
}
