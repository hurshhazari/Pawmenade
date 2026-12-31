/// What the dog says at a given hour of the day (0 to 23).
public func greeting(forHour hour: Int) -> String {
    switch hour {
    case 5..<12:  return "Good morning!"
    case 12..<14: return "Lunch time?"
    case 14..<18: return "Walk break?"
    case 18..<22: return "Dinner soon?"
    default:      return "Bed time..."
    }
}
