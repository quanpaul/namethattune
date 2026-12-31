import Foundation

/// The genre choices, and how each one is found in Apple Music.
struct GenreChoice {
    enum Singers { case girls, boys }
    let name: String
    /// What to search playlists for.
    var search = ""
    /// Genre names that count as this one in the charts.
    var chart: [String] = []
    var singers: Singers?

    static let all: [GenreChoice] = [
        .init(name: "Country", search: "Country", chart: ["Country"]),
        .init(name: "Rap", search: "Rap", chart: ["Rap"]),
        .init(name: "Hip-Hop", search: "Hip-Hop", chart: ["Hip-Hop"]),
        .init(name: "EDM", search: "EDM", chart: ["Electronic", "House", "Dubstep"]),
        .init(name: "Dance", search: "Dance", chart: ["Dance"]),
        .init(name: "Party", search: "Party"),
        .init(name: "Alternative", search: "Alternative", chart: ["Alternative"]),
        .init(name: "Rock", search: "Rock", chart: ["Rock"]),
        .init(name: "Metal", search: "Metal", chart: ["Metal"]),
        .init(name: "Hard Metal", search: "Thrash and Death Metal", chart: ["Death Metal", "Heavy Metal"]),
        .init(name: "Girl Singers Only (All Genres)", singers: .girls),
        .init(name: "Boy Singers Only (All Genres)", singers: .boys),
    ]
    static func named(_ n: String) -> GenreChoice? { all.first { $0.name == n } }

    /// The singer sets cover every genre, so they stand alone: picking one clears the rest, and the other way round.
    static func toggle(_ n: String, in chosen: Set<String>) -> Set<String> {
        if chosen.contains(n) { return chosen.subtracting([n]) }
        if named(n)?.singers != nil { return [n] }
        return chosen.filter { named($0)?.singers == nil }.union([n])
    }
}

/// Apple Music doesn't say who is singing, so the singer sets work from these lists. `from` and `to` are the decades of their big songs.
struct Singer {
    let name: String, from: Int, to: Int
    init(_ n: String, _ from: Int, _ to: Int) { name = n; self.from = from; self.to = to }

    static func list(_ s: GenreChoice.Singers) -> [Singer] { s == .girls ? girls : boys }

    static let girls: [Singer] = [
        .init("Dolly Parton", 1970, 1980), .init("Donna Summer", 1970, 1980), .init("Gloria Gaynor", 1970, 1970), .init("Carole King", 1970, 1970), .init("Aretha Franklin", 1970, 1980), .init("Diana Ross", 1970, 1980),
        .init("Linda Ronstadt", 1970, 1980), .init("Patti Smith", 1970, 1980), .init("Whitney Houston", 1980, 1990), .init("Madonna", 1980, 2000), .init("Cyndi Lauper", 1980, 1980), .init("Tina Turner", 1980, 1990),
        .init("Pat Benatar", 1980, 1980), .init("Joan Jett", 1980, 1980), .init("Janet Jackson", 1980, 2000), .init("Stevie Nicks", 1980, 1980), .init("The Bangles", 1980, 1980), .init("Salt-N-Pepa", 1980, 1990), .init("Kate Bush", 1970, 1980),
        .init("Mariah Carey", 1990, 2000), .init("Celine Dion", 1990, 1990), .init("Shania Twain", 1990, 2000), .init("Alanis Morissette", 1990, 1990), .init("TLC", 1990, 1990), .init("Spice Girls", 1990, 1990), .init("Lauryn Hill", 1990, 1990),
        .init("The Chicks", 1990, 2000), .init("Faith Hill", 1990, 2000), .init("Britney Spears", 1990, 2010), .init("Christina Aguilera", 1990, 2000), .init("Missy Elliott", 1990, 2000), .init("Destiny's Child", 1990, 2000),
        .init("Beyoncé", 2000, 2020), .init("Rihanna", 2000, 2010), .init("Alicia Keys", 2000, 2010), .init("Kelly Clarkson", 2000, 2010), .init("Avril Lavigne", 2000, 2000), .init("P!nk", 2000, 2010), .init("Shakira", 2000, 2020),
        .init("Amy Winehouse", 2000, 2000), .init("Carrie Underwood", 2000, 2010), .init("Lady Gaga", 2000, 2020), .init("Katy Perry", 2000, 2010), .init("Taylor Swift", 2000, 2020), .init("Miranda Lambert", 2000, 2010),
        .init("Adele", 2000, 2020), .init("Nicki Minaj", 2010, 2020), .init("Ariana Grande", 2010, 2020), .init("Lorde", 2010, 2010), .init("Lana Del Rey", 2010, 2020), .init("Selena Gomez", 2010, 2020), .init("Miley Cyrus", 2000, 2020),
        .init("Dua Lipa", 2010, 2020), .init("Billie Eilish", 2010, 2020), .init("Cardi B", 2010, 2020), .init("SZA", 2010, 2020), .init("Kacey Musgraves", 2010, 2020), .init("Olivia Rodrigo", 2020, 2020), .init("Doja Cat", 2010, 2020),
        .init("Megan Thee Stallion", 2010, 2020), .init("Lainey Wilson", 2020, 2020), .init("Sabrina Carpenter", 2020, 2020), .init("Chappell Roan", 2020, 2020), .init("Charli xcx", 2010, 2020), .init("Tate McRae", 2020, 2020), .init("Ella Langley", 2020, 2020),
    ]
    static let boys: [Singer] = [
        .init("Stevie Wonder", 1970, 1980), .init("Elton John", 1970, 1990), .init("Marvin Gaye", 1970, 1980), .init("Al Green", 1970, 1970), .init("Bill Withers", 1970, 1980), .init("Billy Joel", 1970, 1980), .init("David Bowie", 1970, 1980),
        .init("Bruce Springsteen", 1970, 1980), .init("Willie Nelson", 1970, 1980), .init("Rod Stewart", 1970, 1980), .init("John Denver", 1970, 1970), .init("Bob Marley", 1970, 1980), .init("Michael Jackson", 1970, 1990), .init("Prince", 1980, 1990),
        .init("Phil Collins", 1980, 1980), .init("George Michael", 1980, 1990), .init("Lionel Richie", 1980, 1980), .init("Bryan Adams", 1980, 1990), .init("Rick Astley", 1980, 1980), .init("Tom Petty", 1980, 1990), .init("Ozzy Osbourne", 1980, 1990),
        .init("LL Cool J", 1980, 1990), .init("George Strait", 1980, 2000), .init("Garth Brooks", 1990, 1990), .init("2Pac", 1990, 1990), .init("The Notorious B.I.G.", 1990, 1990), .init("Snoop Dogg", 1990, 2000), .init("Backstreet Boys", 1990, 2000),
        .init("Seal", 1990, 1990), .init("Lenny Kravitz", 1990, 1990), .init("Tim McGraw", 1990, 2000), .init("Will Smith", 1990, 1990), .init("Ricky Martin", 1990, 2000), .init("Eminem", 1990, 2020), .init("JAY-Z", 1990, 2010),
        .init("Usher", 1990, 2010), .init("Nelly", 2000, 2000), .init("50 Cent", 2000, 2000), .init("Justin Timberlake", 2000, 2010), .init("John Mayer", 2000, 2010), .init("Kenny Chesney", 2000, 2010), .init("Toby Keith", 1990, 2000),
        .init("Lil Wayne", 2000, 2010), .init("T-Pain", 2000, 2000), .init("Akon", 2000, 2000), .init("Jason Mraz", 2000, 2010), .init("Bruno Mars", 2010, 2020), .init("Drake", 2010, 2020), .init("Ed Sheeran", 2010, 2020), .init("Justin Bieber", 2000, 2020),
        .init("The Weeknd", 2010, 2020), .init("Kendrick Lamar", 2010, 2020), .init("Luke Bryan", 2010, 2010), .init("Chris Stapleton", 2010, 2020), .init("Hozier", 2010, 2020), .init("Shawn Mendes", 2010, 2020), .init("Post Malone", 2010, 2020),
        .init("Travis Scott", 2010, 2020), .init("Harry Styles", 2010, 2020), .init("Bad Bunny", 2010, 2020), .init("Luke Combs", 2010, 2020), .init("Morgan Wallen", 2010, 2020), .init("Lil Nas X", 2010, 2020), .init("Zach Bryan", 2020, 2020),
        .init("Noah Kahan", 2020, 2020), .init("Jelly Roll", 2020, 2020), .init("Benson Boone", 2020, 2020), .init("Teddy Swims", 2020, 2020),
    ]
}
