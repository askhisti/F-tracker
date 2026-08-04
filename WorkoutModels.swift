import Foundation
import SwiftUI

// MARK: - 0. MUSCLE DIAGRAM DATA

enum Muscle: String, Hashable, CaseIterable {
    // Front view
    case chestUpper, chestLower
    case frontDelt, sideDelt
    case bicep, forearm
    case absUpper, absLower, oblique
    case hipFlex
    case quadRectus, quadVastusLat, quadVastusMed
    case tibialis

    // Back view
    case trapUpper, trapMid, rhomboid
    case rearDelt, lat
    case tricep
    case erector
    case glute, hamstring, calf

    var isBackView: Bool {
        switch self {
        case .trapUpper, .trapMid, .rhomboid, .rearDelt, .lat, .tricep, .erector, .glute, .hamstring, .calf: return true
        default: return false
        }
    }

    var isBilateral: Bool {
        switch self {
        case .chestUpper, .chestLower, .absUpper, .absLower, .trapMid, .rhomboid, .erector: return false
        default: return true
        }
    }
}

struct MuscleActivation {
    let primary: [Muscle]
    let secondary: [Muscle]
    static let empty = MuscleActivation(primary: [], secondary: [])
}

struct ExerciseMuscleMap {
    static func activation(for name: String) -> MuscleActivation? { map[name] }
    static func activation(for name: String, muscleGroup: MuscleGroup) -> MuscleActivation {
        map[name] ?? defaultActivation(for: muscleGroup)
    }

    static func defaultActivation(for muscleGroup: MuscleGroup) -> MuscleActivation {
        switch muscleGroup {
        case .chest:
            return MuscleActivation(primary: [.chestUpper, .chestLower], secondary: [.frontDelt, .tricep])
        case .back:
            return MuscleActivation(primary: [.lat, .rhomboid, .trapMid], secondary: [.rearDelt, .bicep, .erector])
        case .legs:
            return MuscleActivation(primary: [.quadRectus, .quadVastusLat, .quadVastusMed, .glute], secondary: [.hamstring, .calf])
        case .shoulders:
            return MuscleActivation(primary: [.frontDelt, .sideDelt, .rearDelt], secondary: [.trapUpper, .tricep])
        case .arms:
            return MuscleActivation(primary: [.bicep, .tricep, .forearm], secondary: [.frontDelt])
        case .core:
            return MuscleActivation(primary: [.absUpper, .absLower, .oblique], secondary: [.hipFlex, .erector])
        case .fullBody:
            return MuscleActivation(primary: [.quadRectus, .glute, .chestUpper, .lat, .absUpper], secondary: [.hamstring, .frontDelt, .tricep])
        }
    }

    static let map: [String: MuscleActivation] = [
        // CHEST
        "Barbell Bench Press": MuscleActivation(primary: [.chestUpper,.chestLower,.frontDelt], secondary: [.tricep,.sideDelt]),
        "Dumbbell Bench Press": MuscleActivation(primary: [.chestUpper,.chestLower,.frontDelt], secondary: [.tricep]),
        "Incline Barbell Press": MuscleActivation(primary: [.chestUpper,.frontDelt], secondary: [.tricep,.chestLower]),
        "Incline Dumbbell Press": MuscleActivation(primary: [.chestUpper,.frontDelt], secondary: [.tricep]),
        "Decline Dumbbell Press": MuscleActivation(primary: [.chestLower], secondary: [.tricep,.frontDelt]),
        "Machine Chest Press": MuscleActivation(primary: [.chestUpper,.chestLower], secondary: [.tricep,.frontDelt]),
        "Cable Crossover / Fly": MuscleActivation(primary: [.chestUpper,.chestLower], secondary: [.frontDelt]),
        "Machine Chest Fly": MuscleActivation(primary: [.chestUpper,.chestLower], secondary: []),
        "Dumbbell Flyes": MuscleActivation(primary: [.chestUpper,.chestLower], secondary: [.frontDelt]),
        "Standard Push-Up": MuscleActivation(primary: [.chestUpper,.chestLower,.frontDelt], secondary: [.tricep,.absUpper]),
        "Decline Push-Up": MuscleActivation(primary: [.chestUpper], secondary: [.tricep,.frontDelt]),
        "Diamond Push-Up": MuscleActivation(primary: [.tricep,.chestLower], secondary: [.frontDelt]),
        "Archer Push-Up": MuscleActivation(primary: [.chestUpper,.chestLower], secondary: [.tricep]),
        "Chest Dips": MuscleActivation(primary: [.chestLower,.tricep], secondary: [.frontDelt]),
        "Isometric Chest Squeeze": MuscleActivation(primary: [.chestUpper,.chestLower], secondary: []),
        "Static Hold Push-Up": MuscleActivation(primary: [.chestUpper,.chestLower], secondary: [.tricep,.absUpper]),
        // BACK
        "Barbell Deadlift": MuscleActivation(primary: [.erector,.glute,.hamstring], secondary: [.trapUpper,.trapMid,.lat,.quadRectus]),
        "Bent-Over Barbell Row": MuscleActivation(primary: [.lat,.rhomboid,.trapMid], secondary: [.bicep,.rearDelt,.erector]),
        "T-Bar Row": MuscleActivation(primary: [.lat,.rhomboid,.trapMid], secondary: [.bicep,.rearDelt]),
        "Seal Row / Pendlay Row": MuscleActivation(primary: [.lat,.rhomboid,.trapMid], secondary: [.bicep]),
        "Dumbbell Row": MuscleActivation(primary: [.lat,.rhomboid], secondary: [.bicep,.rearDelt]),
        "Cable Lat Pulldown": MuscleActivation(primary: [.lat], secondary: [.bicep,.rhomboid,.trapMid]),
        "Seated Cable Row": MuscleActivation(primary: [.lat,.rhomboid,.trapMid], secondary: [.bicep,.rearDelt]),
        "Machine Row": MuscleActivation(primary: [.lat,.rhomboid], secondary: [.bicep]),
        "Pull-Ups": MuscleActivation(primary: [.lat,.bicep], secondary: [.rhomboid,.rearDelt,.trapMid]),
        "Chin-Ups": MuscleActivation(primary: [.lat,.bicep], secondary: [.rhomboid]),
        "Inverted Bodyweight Row": MuscleActivation(primary: [.lat,.rhomboid], secondary: [.bicep]),
        "Back Extensions": MuscleActivation(primary: [.erector,.glute], secondary: [.hamstring]),
        "Superman Hold": MuscleActivation(primary: [.erector,.glute], secondary: [.hamstring,.trapMid]),
        "Dead Hang": MuscleActivation(primary: [.lat], secondary: [.forearm,.bicep]),
        "Flexed-Arm Hang": MuscleActivation(primary: [.lat,.bicep], secondary: [.forearm]),
        "Batwing Hold": MuscleActivation(primary: [.rhomboid,.trapMid], secondary: [.rearDelt]),
        // LEGS
        "Barbell High-Bar Squat": MuscleActivation(primary: [.quadRectus,.quadVastusLat,.quadVastusMed,.glute], secondary: [.hamstring,.erector]),
        "Goblet Squat": MuscleActivation(primary: [.quadRectus,.quadVastusMed,.glute], secondary: [.hamstring,.absUpper]),
        "Machine Leg Press": MuscleActivation(primary: [.quadRectus,.quadVastusLat,.glute], secondary: [.hamstring]),
        "Reverse Band Box Squat": MuscleActivation(primary: [.quadRectus,.quadVastusLat,.glute], secondary: [.hamstring,.erector]),
        "Bulgarian Split Squat": MuscleActivation(primary: [.quadRectus,.glute], secondary: [.hamstring,.hipFlex]),
        "Walking Lunges": MuscleActivation(primary: [.quadRectus,.glute], secondary: [.hamstring,.quadVastusMed]),
        "Machine Leg Extension": MuscleActivation(primary: [.quadRectus,.quadVastusLat,.quadVastusMed], secondary: []),
        "Romanian Deadlift (RDL)": MuscleActivation(primary: [.hamstring,.glute], secondary: [.erector,.lat]),
        "Barbell Hip Thrust": MuscleActivation(primary: [.glute], secondary: [.hamstring,.absLower]),
        "Lying Hamstring Curl": MuscleActivation(primary: [.hamstring], secondary: []),
        "Cable Pull-Through": MuscleActivation(primary: [.glute,.hamstring], secondary: [.erector]),
        "Standing Calf Raise": MuscleActivation(primary: [.calf], secondary: [.tibialis]),
        "Seated Calf Raise": MuscleActivation(primary: [.calf], secondary: []),
        "Pistol Squat": MuscleActivation(primary: [.quadRectus,.quadVastusMed,.glute], secondary: [.hamstring,.calf]),
        "Bodyweight Jump Squat": MuscleActivation(primary: [.quadRectus,.glute], secondary: [.calf,.hamstring]),
        "Nordic Hamstring Curl": MuscleActivation(primary: [.hamstring], secondary: [.glute,.calf]),
        "Single-Leg Glute Bridge": MuscleActivation(primary: [.glute], secondary: [.hamstring,.absLower]),
        "Bodyweight Edge Raise": MuscleActivation(primary: [.tibialis], secondary: []),
        "Wall Sit": MuscleActivation(primary: [.quadRectus,.quadVastusLat,.quadVastusMed], secondary: [.glute]),
        "Low Squat Hold": MuscleActivation(primary: [.quadRectus,.glute], secondary: [.hamstring]),
        "Isometric Leg Extension": MuscleActivation(primary: [.quadRectus], secondary: []),
        "Glute Bridge Hold": MuscleActivation(primary: [.glute], secondary: [.hamstring]),
        "Static Lunge Hold": MuscleActivation(primary: [.quadRectus,.glute], secondary: [.hamstring]),
        "Calf Raise Hold": MuscleActivation(primary: [.calf], secondary: []),
        // SHOULDERS
        "Barbell Overhead Press": MuscleActivation(primary: [.frontDelt,.sideDelt], secondary: [.tricep,.trapUpper]),
        "Seated Dumbbell Press": MuscleActivation(primary: [.frontDelt,.sideDelt], secondary: [.tricep]),
        "Z Press": MuscleActivation(primary: [.frontDelt,.sideDelt], secondary: [.tricep,.absUpper]),
        "Arnold Press": MuscleActivation(primary: [.frontDelt,.sideDelt,.rearDelt], secondary: [.tricep]),
        "Machine Shoulder Press": MuscleActivation(primary: [.frontDelt,.sideDelt], secondary: [.tricep]),
        "Lateral Raises": MuscleActivation(primary: [.sideDelt], secondary: [.trapUpper]),
        "Cable Lateral Raise": MuscleActivation(primary: [.sideDelt], secondary: [.trapUpper]),
        "Front Raises": MuscleActivation(primary: [.frontDelt], secondary: [.chestUpper]),
        "Upright Row": MuscleActivation(primary: [.sideDelt,.trapUpper], secondary: [.frontDelt,.bicep]),
        "Cable Face Pulls": MuscleActivation(primary: [.rearDelt,.trapMid], secondary: [.rhomboid]),
        "Reverse Pec Deck": MuscleActivation(primary: [.rearDelt,.rhomboid], secondary: [.trapMid]),
        "Shrugs": MuscleActivation(primary: [.trapUpper], secondary: [.sideDelt]),
        "Pike Push-Up": MuscleActivation(primary: [.frontDelt,.sideDelt], secondary: [.tricep]),
        "Handstand Push-Up": MuscleActivation(primary: [.frontDelt,.sideDelt], secondary: [.tricep,.trapUpper]),
        "Lateral Raise Hold": MuscleActivation(primary: [.sideDelt], secondary: [.trapUpper]),
        "Overhead Hold": MuscleActivation(primary: [.frontDelt,.sideDelt,.tricep], secondary: [.trapUpper]),
        // ARMS
        "Barbell Bicep Curls": MuscleActivation(primary: [.bicep], secondary: [.forearm]),
        "Dumbbell Alternating Curl": MuscleActivation(primary: [.bicep], secondary: [.forearm]),
        "Cable Bicep Curl": MuscleActivation(primary: [.bicep], secondary: [.forearm]),
        "Hammer Curls": MuscleActivation(primary: [.bicep,.forearm], secondary: []),
        "Preacher Curls": MuscleActivation(primary: [.bicep], secondary: []),
        "Concentration Curls": MuscleActivation(primary: [.bicep], secondary: []),
        "Tricep Pushdown": MuscleActivation(primary: [.tricep], secondary: [.forearm]),
        "Cable Triceps Pushdown": MuscleActivation(primary: [.tricep], secondary: [.forearm]),
        "Barbell Skullcrushers": MuscleActivation(primary: [.tricep], secondary: []),
        "Close-Grip Bench Press": MuscleActivation(primary: [.tricep,.chestLower], secondary: [.frontDelt]),
        "Cable Tricep Extension": MuscleActivation(primary: [.tricep], secondary: []),
        "Tricep Kickbacks": MuscleActivation(primary: [.tricep], secondary: []),
        "Dips": MuscleActivation(primary: [.tricep,.chestLower], secondary: [.frontDelt]),
        "Bench Dips": MuscleActivation(primary: [.tricep], secondary: [.frontDelt]),
        "Bodyweight Pelican Curl": MuscleActivation(primary: [.bicep], secondary: [.forearm]),
        "Tiger Bend Hold": MuscleActivation(primary: [.tricep,.frontDelt], secondary: []),
        "Isometric Bicep Curl": MuscleActivation(primary: [.bicep], secondary: [.forearm]),
        "Triceps Extension Hold": MuscleActivation(primary: [.tricep], secondary: []),
        "Fingertip Push-Up Hold": MuscleActivation(primary: [.forearm,.chestUpper], secondary: [.tricep]),
        // CORE
        "Weighted Cable Crunch": MuscleActivation(primary: [.absUpper,.absLower], secondary: [.oblique]),
        "Cable Woodchop": MuscleActivation(primary: [.oblique], secondary: [.absUpper,.absLower]),
        "Decline Bar Press Sit-Up": MuscleActivation(primary: [.absUpper,.absLower], secondary: [.hipFlex]),
        "Russian Twists": MuscleActivation(primary: [.oblique], secondary: [.absUpper]),
        "Hanging Leg Raise": MuscleActivation(primary: [.absLower,.hipFlex], secondary: [.absUpper,.oblique]),
        "Lying Leg Raises": MuscleActivation(primary: [.absLower,.hipFlex], secondary: [.absUpper]),
        "Ab Wheel Rollout": MuscleActivation(primary: [.absUpper,.absLower], secondary: [.oblique,.lat]),
        "V-Ups": MuscleActivation(primary: [.absUpper,.absLower,.hipFlex], secondary: [.oblique]),
        "V-Sit Cross Jab": MuscleActivation(primary: [.oblique,.absUpper], secondary: [.hipFlex]),
        "Bicycle Crunches": MuscleActivation(primary: [.oblique,.absUpper,.absLower], secondary: [.hipFlex]),
        "Crunches": MuscleActivation(primary: [.absUpper], secondary: [.absLower]),
        "Straight Arm Plank": MuscleActivation(primary: [.absUpper,.absLower], secondary: [.oblique,.tricep,.frontDelt]),
        "Forearm Plank": MuscleActivation(primary: [.absUpper,.absLower], secondary: [.oblique,.erector]),
        "Side Plank": MuscleActivation(primary: [.oblique], secondary: [.absUpper,.sideDelt]),
        "Hollow Body Hold": MuscleActivation(primary: [.absUpper,.absLower,.hipFlex], secondary: [.oblique]),
        "Cable Pallof Press": MuscleActivation(primary: [.oblique,.absUpper], secondary: [.frontDelt]),
        // FULL BODY
        "Burpees": MuscleActivation(primary: [.quadRectus,.chestUpper,.frontDelt], secondary: [.tricep,.absUpper,.hamstring]),
        "Box Jumps": MuscleActivation(primary: [.quadRectus,.glute,.calf], secondary: [.hamstring]),
        "Kettlebell Swings": MuscleActivation(primary: [.glute,.hamstring], secondary: [.erector,.lat,.frontDelt]),
        "Snatch": MuscleActivation(primary: [.glute,.hamstring,.trapUpper], secondary: [.quadRectus,.frontDelt,.erector]),
        "Clean and Jerk": MuscleActivation(primary: [.glute,.hamstring,.trapUpper], secondary: [.quadRectus,.erector,.frontDelt]),
        "Kettlebell Windmill": MuscleActivation(primary: [.oblique,.glute], secondary: [.hamstring,.sideDelt,.lat]),
        "Farmer's Walk": MuscleActivation(primary: [.trapUpper,.forearm], secondary: [.quadRectus,.glute,.erector]),
        "Suitcase Carry": MuscleActivation(primary: [.oblique,.trapUpper,.forearm], secondary: [.quadRectus,.glute]),
        "Bottoms-Up Kettlebell Walk": MuscleActivation(primary: [.frontDelt,.forearm], secondary: [.trapUpper,.oblique]),
        "Mountain Climbers": MuscleActivation(primary: [.absUpper,.hipFlex], secondary: [.frontDelt,.quadRectus,.tricep]),
        "Rowing Machine": MuscleActivation(primary: [.lat,.rhomboid], secondary: [.bicep,.erector,.glute,.hamstring]),
        // DEFAULT PLAN exercises (may differ slightly in name)
        "Back Squat": MuscleActivation(primary: [.quadRectus,.quadVastusLat,.quadVastusMed,.glute], secondary: [.hamstring,.erector]),
        "Leg Press": MuscleActivation(primary: [.quadRectus,.quadVastusLat,.glute], secondary: [.hamstring]),
        "Walking Lunge": MuscleActivation(primary: [.quadRectus,.glute], secondary: [.hamstring,.quadVastusMed]),
        "Eccentric Step-Down": MuscleActivation(primary: [.quadRectus,.quadVastusMed], secondary: [.glute,.hamstring]),
        "Terminal Knee Extension": MuscleActivation(primary: [.quadVastusMed], secondary: [.quadRectus]),
        "Clamshells with Band": MuscleActivation(primary: [.glute], secondary: [.hamstring]),
        "Dead Bug": MuscleActivation(primary: [.absLower,.absUpper], secondary: [.oblique,.hipFlex]),
        "Plank": MuscleActivation(primary: [.absUpper,.absLower], secondary: [.oblique,.erector]),
        "Deadlift": MuscleActivation(primary: [.erector,.glute,.hamstring], secondary: [.trapUpper,.trapMid,.lat,.quadRectus]),
        "Romanian Deadlift": MuscleActivation(primary: [.hamstring,.glute], secondary: [.erector,.lat]),
        "Step-Ups": MuscleActivation(primary: [.quadRectus,.glute], secondary: [.hamstring,.calf]),
        "Leg Curl": MuscleActivation(primary: [.hamstring], secondary: []),
        "Calf Raise Single-Leg": MuscleActivation(primary: [.calf], secondary: [.tibialis]),
        "Tibialis Anterior Raise": MuscleActivation(primary: [.tibialis], secondary: []),
        "Wall Sit at 45 degrees": MuscleActivation(primary: [.quadRectus,.quadVastusMed], secondary: [.glute]),
        "Lateral Band Walk": MuscleActivation(primary: [.glute], secondary: [.quadVastusLat]),
        "Bird Dog": MuscleActivation(primary: [.erector,.glute], secondary: [.absLower,.oblique]),
        "Hanging Knee Raise": MuscleActivation(primary: [.absLower,.hipFlex], secondary: [.absUpper]),
        // Default plan name variants (different from database names)
        "Barbell Bent-Over Row": MuscleActivation(primary: [.lat,.rhomboid,.trapMid], secondary: [.bicep,.rearDelt,.erector]),
        "Incline DB Press": MuscleActivation(primary: [.chestUpper,.frontDelt], secondary: [.tricep]),
        "DB Lateral Raise": MuscleActivation(primary: [.sideDelt], secondary: [.trapUpper]),
        "Face Pulls": MuscleActivation(primary: [.rearDelt,.trapMid], secondary: [.rhomboid]),
        "Barbell or DB Curl": MuscleActivation(primary: [.bicep], secondary: [.forearm]),
        "Weighted Pull-Ups or Lat Pulldown": MuscleActivation(primary: [.lat,.bicep], secondary: [.rhomboid,.rearDelt,.trapMid]),
        "DB Single-Arm Row": MuscleActivation(primary: [.lat,.rhomboid], secondary: [.bicep,.rearDelt]),
        "Rear Delt Fly": MuscleActivation(primary: [.rearDelt,.rhomboid], secondary: [.trapMid]),
        "Hammer Curl": MuscleActivation(primary: [.bicep,.forearm], secondary: []),
        "Overhead Tricep Extension": MuscleActivation(primary: [.tricep], secondary: []),
        "DB Shrugs": MuscleActivation(primary: [.trapUpper], secondary: [.sideDelt]),
        "Pallof Press": MuscleActivation(primary: [.oblique,.absUpper], secondary: [.frontDelt]),
        "Russian Twist": MuscleActivation(primary: [.oblique], secondary: [.absUpper]),
    ]
}

// MARK: - 1. EXERCISE DATABASE & CATEGORIZATION

enum MuscleGroup: String, Codable, CaseIterable, Identifiable {
    case chest = "Chest"
    case back = "Back"
    case legs = "Legs"
    case shoulders = "Shoulders"
    case arms = "Arms"
    case core = "Core"
    case fullBody = "Full Body"
    
    var id: String { rawValue }
    
    var systemImage: String {
        switch self {
        case .chest: return "figure.strengthtraining.traditional"
        case .back: return "figure.climbing"
        case .legs: return "figure.run"
        case .shoulders: return "figure.gymnastics"
        case .arms: return "dumbbell.fill"
        case .core: return "figure.core.training"
        case .fullBody: return "figure.cross.training"
        }
    }
}

enum ExerciseType: String, Codable, CaseIterable, Identifiable {
    case weight = "Weight"
    case bodyweight = "Bodyweight"
    case time = "Time-Based"
    
    var id: String { rawValue }
    
    var systemImage: String {
        switch self {
        case .weight: return "dumbbell.fill"
        case .bodyweight: return "figure.step.training"
        case .time: return "timer"
        }
    }
}

struct ExerciseDefinition: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let muscleGroup: MuscleGroup
    let type: ExerciseType
    let systemImage: String
    
    init(id: UUID = UUID(), name: String, muscleGroup: MuscleGroup, type: ExerciseType, systemImage: String? = nil) {
        self.id = id
        self.name = name
        self.muscleGroup = muscleGroup
        self.type = type
        self.systemImage = systemImage ?? type.systemImage
    }
}

// A robust, comprehensive database of standard gym exercises
struct ExerciseDatabase {
    static let all: [ExerciseDefinition] = [
        // CHEST
        ExerciseDefinition(name: "Barbell Bench Press", muscleGroup: .chest, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Dumbbell Bench Press", muscleGroup: .chest, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Incline Barbell Press", muscleGroup: .chest, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Incline Dumbbell Press", muscleGroup: .chest, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Decline Dumbbell Press", muscleGroup: .chest, type: .weight, systemImage: "dumbbell"),
        ExerciseDefinition(name: "Machine Chest Press", muscleGroup: .chest, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Cable Crossover / Fly", muscleGroup: .chest, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Machine Chest Fly", muscleGroup: .chest, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Dumbbell Flyes", muscleGroup: .chest, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Standard Push-Up", muscleGroup: .chest, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Decline Push-Up", muscleGroup: .chest, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Diamond Push-Up", muscleGroup: .chest, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Archer Push-Up", muscleGroup: .chest, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Chest Dips", muscleGroup: .chest, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Isometric Chest Squeeze", muscleGroup: .chest, type: .time, systemImage: "timer"),
        ExerciseDefinition(name: "Static Hold Push-Up", muscleGroup: .chest, type: .time, systemImage: "stopwatch.fill"),
        
        // BACK
        ExerciseDefinition(name: "Barbell Deadlift", muscleGroup: .legs, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Bent-Over Barbell Row", muscleGroup: .back, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "T-Bar Row", muscleGroup: .back, type: .weight, systemImage: "figure.rowing"),
        ExerciseDefinition(name: "Seal Row / Pendlay Row", muscleGroup: .back, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Dumbbell Row", muscleGroup: .back, type: .weight, systemImage: "dumbbell"),
        ExerciseDefinition(name: "Cable Lat Pulldown", muscleGroup: .back, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Seated Cable Row", muscleGroup: .back, type: .weight, systemImage: "figure.rowing"),
        ExerciseDefinition(name: "Machine Row", muscleGroup: .back, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Pull-Ups", muscleGroup: .back, type: .bodyweight, systemImage: "figure.climbing"),
        ExerciseDefinition(name: "Chin-Ups", muscleGroup: .back, type: .bodyweight, systemImage: "figure.climbing"),
        ExerciseDefinition(name: "Inverted Bodyweight Row", muscleGroup: .back, type: .bodyweight, systemImage: "figure.rowing"),
        ExerciseDefinition(name: "Back Extensions", muscleGroup: .back, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Superman Hold", muscleGroup: .back, type: .time, systemImage: "stopwatch"),
        ExerciseDefinition(name: "Dead Hang", muscleGroup: .back, type: .time, systemImage: "timer"),
        ExerciseDefinition(name: "Flexed-Arm Hang", muscleGroup: .back, type: .time, systemImage: "stopwatch.fill"),
        ExerciseDefinition(name: "Batwing Hold", muscleGroup: .back, type: .time, systemImage: "stopwatch"),
        
        // LEGS (Anterior & Posterior Chain)
        ExerciseDefinition(name: "Barbell High-Bar Squat", muscleGroup: .legs, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Goblet Squat", muscleGroup: .legs, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Machine Leg Press", muscleGroup: .legs, type: .weight, systemImage: "figure.step.training"),
        ExerciseDefinition(name: "Reverse Band Box Squat", muscleGroup: .legs, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Bulgarian Split Squat", muscleGroup: .legs, type: .weight, systemImage: "figure.step.training"),
        ExerciseDefinition(name: "Walking Lunges", muscleGroup: .legs, type: .weight, systemImage: "figure.walk"),
        ExerciseDefinition(name: "Machine Leg Extension", muscleGroup: .legs, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Romanian Deadlift (RDL)", muscleGroup: .legs, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Barbell Hip Thrust", muscleGroup: .legs, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Lying Hamstring Curl", muscleGroup: .legs, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Cable Pull-Through", muscleGroup: .legs, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Standing Calf Raise", muscleGroup: .legs, type: .weight, systemImage: "figure.step.training"),
        ExerciseDefinition(name: "Seated Calf Raise", muscleGroup: .legs, type: .weight, systemImage: "figure.step.training"),
        ExerciseDefinition(name: "Pistol Squat", muscleGroup: .legs, type: .bodyweight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Bodyweight Jump Squat", muscleGroup: .legs, type: .bodyweight, systemImage: "figure.highintensity.intervaltraining"),
        ExerciseDefinition(name: "Nordic Hamstring Curl", muscleGroup: .legs, type: .bodyweight, systemImage: "figure.flexibility"),
        ExerciseDefinition(name: "Single-Leg Glute Bridge", muscleGroup: .legs, type: .bodyweight, systemImage: "figure.flexibility"),
        ExerciseDefinition(name: "Bodyweight Edge Raise", muscleGroup: .legs, type: .bodyweight, systemImage: "figure.step.training"),
        ExerciseDefinition(name: "Wall Sit", muscleGroup: .legs, type: .time, systemImage: "stopwatch.fill"),
        ExerciseDefinition(name: "Low Squat Hold", muscleGroup: .legs, type: .time, systemImage: "timer"),
        ExerciseDefinition(name: "Isometric Leg Extension", muscleGroup: .legs, type: .time, systemImage: "stopwatch"),
        ExerciseDefinition(name: "Glute Bridge Hold", muscleGroup: .legs, type: .time, systemImage: "stopwatch.fill"),
        ExerciseDefinition(name: "Static Lunge Hold", muscleGroup: .legs, type: .time, systemImage: "timer"),
        ExerciseDefinition(name: "Calf Raise Hold", muscleGroup: .legs, type: .time, systemImage: "stopwatch"),
        
        // SHOULDERS
        ExerciseDefinition(name: "Barbell Overhead Press", muscleGroup: .shoulders, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Seated Dumbbell Press", muscleGroup: .shoulders, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Z Press", muscleGroup: .shoulders, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Arnold Press", muscleGroup: .shoulders, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Machine Shoulder Press", muscleGroup: .shoulders, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Lateral Raises", muscleGroup: .shoulders, type: .weight, systemImage: "dumbbell"),
        ExerciseDefinition(name: "Cable Lateral Raise", muscleGroup: .shoulders, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Front Raises", muscleGroup: .shoulders, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Upright Row", muscleGroup: .shoulders, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Cable Face Pulls", muscleGroup: .shoulders, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Reverse Pec Deck", muscleGroup: .shoulders, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Shrugs", muscleGroup: .shoulders, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Pike Push-Up", muscleGroup: .shoulders, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Handstand Push-Up", muscleGroup: .shoulders, type: .bodyweight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Lateral Raise Hold", muscleGroup: .shoulders, type: .time, systemImage: "stopwatch.fill"),
        ExerciseDefinition(name: "Overhead Hold", muscleGroup: .shoulders, type: .time, systemImage: "timer"),
        
        // ARMS
        ExerciseDefinition(name: "Barbell Bicep Curls", muscleGroup: .arms, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Dumbbell Alternating Curl", muscleGroup: .arms, type: .weight, systemImage: "dumbbell"),
        ExerciseDefinition(name: "Cable Bicep Curl", muscleGroup: .arms, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Hammer Curls", muscleGroup: .arms, type: .weight, systemImage: "dumbbell"),
        ExerciseDefinition(name: "Preacher Curls", muscleGroup: .arms, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Concentration Curls", muscleGroup: .arms, type: .weight, systemImage: "dumbbell.fill"),
        ExerciseDefinition(name: "Tricep Pushdown", muscleGroup: .arms, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Cable Triceps Pushdown", muscleGroup: .arms, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Barbell Skullcrushers", muscleGroup: .arms, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Close-Grip Bench Press", muscleGroup: .arms, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Cable Tricep Extension", muscleGroup: .arms, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Tricep Kickbacks", muscleGroup: .arms, type: .weight, systemImage: "dumbbell"),
        ExerciseDefinition(name: "Dips", muscleGroup: .arms, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Bench Dips", muscleGroup: .arms, type: .bodyweight, systemImage: "figure.step.training"),
        ExerciseDefinition(name: "Bodyweight Pelican Curl", muscleGroup: .arms, type: .bodyweight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Tiger Bend Hold", muscleGroup: .arms, type: .bodyweight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Isometric Bicep Curl", muscleGroup: .arms, type: .time, systemImage: "timer"),
        ExerciseDefinition(name: "Triceps Extension Hold", muscleGroup: .arms, type: .time, systemImage: "stopwatch.fill"),
        ExerciseDefinition(name: "Fingertip Push-Up Hold", muscleGroup: .arms, type: .time, systemImage: "timer"),
        
        // CORE
        ExerciseDefinition(name: "Weighted Cable Crunch", muscleGroup: .core, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Cable Woodchop", muscleGroup: .core, type: .weight, systemImage: "figure.gymnastics"),
        ExerciseDefinition(name: "Decline Bar Press Sit-Up", muscleGroup: .core, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Russian Twists", muscleGroup: .core, type: .weight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Hanging Leg Raise", muscleGroup: .core, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Lying Leg Raises", muscleGroup: .core, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Ab Wheel Rollout", muscleGroup: .core, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "V-Ups", muscleGroup: .core, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "V-Sit Cross Jab", muscleGroup: .core, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Bicycle Crunches", muscleGroup: .core, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Crunches", muscleGroup: .core, type: .bodyweight, systemImage: "figure.core.training"),
        ExerciseDefinition(name: "Straight Arm Plank", muscleGroup: .core, type: .time, systemImage: "timer"),
        ExerciseDefinition(name: "Forearm Plank", muscleGroup: .core, type: .time, systemImage: "stopwatch.fill"),
        ExerciseDefinition(name: "Side Plank", muscleGroup: .core, type: .time, systemImage: "timer"),
        ExerciseDefinition(name: "Hollow Body Hold", muscleGroup: .core, type: .time, systemImage: "stopwatch.fill"),
        ExerciseDefinition(name: "Cable Pallof Press", muscleGroup: .core, type: .time, systemImage: "timer"),
        
        // FULL BODY (Including Loaded Carries)
        ExerciseDefinition(name: "Burpees", muscleGroup: .fullBody, type: .bodyweight, systemImage: "figure.highintensity.intervaltraining"),
        ExerciseDefinition(name: "Box Jumps", muscleGroup: .fullBody, type: .bodyweight, systemImage: "figure.step.training"),
        ExerciseDefinition(name: "Kettlebell Swings", muscleGroup: .fullBody, type: .weight, systemImage: "figure.cross.training"),
        ExerciseDefinition(name: "Snatch", muscleGroup: .fullBody, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Clean and Jerk", muscleGroup: .fullBody, type: .weight, systemImage: "figure.strengthtraining.traditional"),
        ExerciseDefinition(name: "Kettlebell Windmill", muscleGroup: .fullBody, type: .weight, systemImage: "figure.cross.training"),
        ExerciseDefinition(name: "Farmer's Walk", muscleGroup: .fullBody, type: .time, systemImage: "figure.walk"),
        ExerciseDefinition(name: "Suitcase Carry", muscleGroup: .fullBody, type: .time, systemImage: "figure.walk"),
        ExerciseDefinition(name: "Bottoms-Up Kettlebell Walk", muscleGroup: .fullBody, type: .time, systemImage: "figure.walk"),
        ExerciseDefinition(name: "Mountain Climbers", muscleGroup: .fullBody, type: .time, systemImage: "stopwatch"),
        ExerciseDefinition(name: "Rowing Machine", muscleGroup: .fullBody, type: .time, systemImage: "figure.rowing")
    ]

    static func definition(named name: String) -> ExerciseDefinition? {
        all.first { $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }
}

struct ExerciseVisualMetadata {
    let type: ExerciseType
    let muscleGroup: MuscleGroup
    let systemImage: String
}

enum ExerciseMetadataResolver {
    static func metadata(
        for name: String,
        type explicitType: ExerciseType? = nil,
        muscleGroup explicitMuscleGroup: MuscleGroup? = nil,
        systemImage explicitSystemImage: String? = nil
    ) -> ExerciseVisualMetadata {
        let resolved = ExerciseDatabase.definition(named: name).map {
            ExerciseVisualMetadata(type: $0.type, muscleGroup: $0.muscleGroup, systemImage: $0.systemImage)
        } ?? aliases[normalized(name)] ?? inferredMetadata(for: name)

        return ExerciseVisualMetadata(
            type: explicitType ?? resolved.type,
            muscleGroup: explicitMuscleGroup ?? resolved.muscleGroup,
            systemImage: explicitSystemImage ?? resolved.systemImage
        )
    }

    static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func hasCuratedMetadata(for name: String) -> Bool {
        ExerciseDatabase.definition(named: name) != nil || aliases[normalized(name)] != nil
    }

    private static let aliases: [String: ExerciseVisualMetadata] = [
        normalized("Back Squat"): ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: "figure.strengthtraining.traditional"),
        normalized("Leg Press"): ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: "figure.step.training"),
        normalized("Walking Lunge"): ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: "figure.walk"),
        normalized("Eccentric Step-Down"): ExerciseVisualMetadata(type: .bodyweight, muscleGroup: .legs, systemImage: "figure.step.training"),
        normalized("Terminal Knee Extension"): ExerciseVisualMetadata(type: .bodyweight, muscleGroup: .legs, systemImage: "figure.flexibility"),
        normalized("Clamshells with Band"): ExerciseVisualMetadata(type: .bodyweight, muscleGroup: .legs, systemImage: "figure.core.training"),
        normalized("Dead Bug"): ExerciseVisualMetadata(type: .bodyweight, muscleGroup: .core, systemImage: "figure.core.training"),
        normalized("Plank"): ExerciseVisualMetadata(type: .time, muscleGroup: .core, systemImage: "timer"),
        normalized("Deadlift"): ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: "figure.strengthtraining.traditional"),
        normalized("Romanian Deadlift"): ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: "figure.strengthtraining.traditional"),
        normalized("Step-Ups"): ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: "figure.step.training"),
        normalized("Leg Curl"): ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: "figure.flexibility"),
        normalized("Calf Raise Single-Leg"): ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: "figure.step.training"),
        normalized("Tibialis Anterior Raise"): ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: "figure.step.training"),
        normalized("Wall Sit at 45 degrees"): ExerciseVisualMetadata(type: .time, muscleGroup: .legs, systemImage: "timer"),
        normalized("Lateral Band Walk"): ExerciseVisualMetadata(type: .bodyweight, muscleGroup: .legs, systemImage: "figure.walk"),
        normalized("Bird Dog"): ExerciseVisualMetadata(type: .bodyweight, muscleGroup: .core, systemImage: "figure.core.training"),
        normalized("Hanging Knee Raise"): ExerciseVisualMetadata(type: .bodyweight, muscleGroup: .core, systemImage: "figure.core.training"),
        normalized("Barbell Bent-Over Row"): ExerciseVisualMetadata(type: .weight, muscleGroup: .back, systemImage: "figure.strengthtraining.traditional"),
        normalized("Incline DB Press"): ExerciseVisualMetadata(type: .weight, muscleGroup: .chest, systemImage: "dumbbell.fill"),
        normalized("DB Lateral Raise"): ExerciseVisualMetadata(type: .weight, muscleGroup: .shoulders, systemImage: "dumbbell"),
        normalized("Face Pulls"): ExerciseVisualMetadata(type: .weight, muscleGroup: .shoulders, systemImage: "figure.gymnastics"),
        normalized("Barbell or DB Curl"): ExerciseVisualMetadata(type: .weight, muscleGroup: .arms, systemImage: "dumbbell"),
        normalized("Weighted Pull-Ups or Lat Pulldown"): ExerciseVisualMetadata(type: .weight, muscleGroup: .back, systemImage: "figure.climbing"),
        normalized("DB Single-Arm Row"): ExerciseVisualMetadata(type: .weight, muscleGroup: .back, systemImage: "dumbbell"),
        normalized("Rear Delt Fly"): ExerciseVisualMetadata(type: .weight, muscleGroup: .shoulders, systemImage: "figure.gymnastics"),
        normalized("Hammer Curl"): ExerciseVisualMetadata(type: .weight, muscleGroup: .arms, systemImage: "dumbbell"),
        normalized("Overhead Tricep Extension"): ExerciseVisualMetadata(type: .weight, muscleGroup: .arms, systemImage: "dumbbell"),
        normalized("DB Shrugs"): ExerciseVisualMetadata(type: .weight, muscleGroup: .shoulders, systemImage: "dumbbell.fill"),
        normalized("Pallof Press"): ExerciseVisualMetadata(type: .weight, muscleGroup: .core, systemImage: "figure.core.training"),
        normalized("Russian Twist"): ExerciseVisualMetadata(type: .weight, muscleGroup: .core, systemImage: "figure.core.training")
    ]

    private static func inferredMetadata(for name: String) -> ExerciseVisualMetadata {
        let n = normalized(name)
        if n.contains("squat") || n.contains("lunge") || n.contains("deadlift") || n.contains("leg") || n.contains("calf") || n.contains("step") {
            return ExerciseVisualMetadata(type: .weight, muscleGroup: .legs, systemImage: n.contains("step") ? "figure.step.training" : "figure.strengthtraining.traditional")
        }
        if n.contains("raise") || n.contains("delt") || n.contains("shoulder") || n.contains("overhead") || n.contains("shrug") {
            return ExerciseVisualMetadata(type: .weight, muscleGroup: .shoulders, systemImage: "dumbbell")
        }
        if n.contains("press") || n.contains("fly") || n.contains("push-up") {
            return ExerciseVisualMetadata(type: .weight, muscleGroup: .chest, systemImage: n.contains("push-up") ? "figure.core.training" : "dumbbell.fill")
        }
        if n.contains("row") || n.contains("pull-up") || n.contains("pulldown") || n.contains("chin-up") {
            return ExerciseVisualMetadata(type: .weight, muscleGroup: .back, systemImage: n.contains("row") ? "figure.rowing" : "figure.climbing")
        }
        if n.contains("curl") || n.contains("tricep") || n.contains("dip") {
            return ExerciseVisualMetadata(type: .weight, muscleGroup: .arms, systemImage: "dumbbell")
        }
        if n.contains("plank") || n.contains("crunch") || n.contains("twist") || n.contains("bug") || n.contains("pallof") || n.contains("core") {
            return ExerciseVisualMetadata(type: .time, muscleGroup: .core, systemImage: "figure.core.training")
        }
        return ExerciseVisualMetadata(type: .weight, muscleGroup: .fullBody, systemImage: "figure.cross.training")
    }
}


// MARK: - 2. WORKOUT STRUCTURES

enum WorkoutKind: String, Codable, CaseIterable {
    case training
    case rest
}

enum WorkoutFocus: String, Codable, Hashable {
    case lower
    case upper
}

struct WorkoutTemplate: Identifiable, Codable, Hashable {
    let id: UUID
    let cycleDay: Int
    var title: String
    var subtitle: String
    let kind: WorkoutKind
    var estimatedMinutes: Int?
    var exercises: [ExerciseTemplate]
    var dailyActions: [DailyAction]
    var storedFocus: WorkoutFocus?

    var focus: WorkoutFocus {
        storedFocus ?? (title.localizedCaseInsensitiveContains("Lower") ? .lower : .upper)
    }

    init(
        id: UUID = UUID(),
        cycleDay: Int,
        title: String,
        subtitle: String,
        kind: WorkoutKind,
        estimatedMinutes: Int?,
        exercises: [ExerciseTemplate] = [],
        dailyActions: [DailyAction] = [],
        storedFocus: WorkoutFocus? = nil
    ) {
        self.id = id
        self.cycleDay = cycleDay
        self.title = title
        self.subtitle = subtitle
        self.kind = kind
        self.estimatedMinutes = estimatedMinutes
        self.exercises = exercises
        self.dailyActions = dailyActions
        self.storedFocus = storedFocus
    }
}

struct ExerciseTemplate: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var section: String
    var targetSets: Int
    var targetReps: String
    var notes: String
    var type: ExerciseType
    var muscleGroup: MuscleGroup
    var systemImage: String

    init(
        id: UUID = UUID(),
        name: String,
        section: String = "Main",
        targetSets: Int,
        targetReps: String,
        notes: String,
        type: ExerciseType? = nil,
        muscleGroup: MuscleGroup? = nil,
        systemImage: String? = nil
    ) {
        let metadata = ExerciseMetadataResolver.metadata(for: name, type: type, muscleGroup: muscleGroup, systemImage: systemImage)
        self.id = id
        self.name = name
        self.section = section
        self.targetSets = targetSets
        self.targetReps = targetReps
        self.notes = notes
        self.type = metadata.type
        self.muscleGroup = metadata.muscleGroup
        self.systemImage = metadata.systemImage
    }
    
    private enum CodingKeys: String, CodingKey {
        case id, name, section, targetSets, targetReps, notes, type, muscleGroup, systemImage
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        section = try container.decodeIfPresent(String.self, forKey: .section) ?? "Main"
        targetSets = try container.decode(Int.self, forKey: .targetSets)
        targetReps = try container.decode(String.self, forKey: .targetReps)
        notes = try container.decode(String.self, forKey: .notes)
        let metadata = ExerciseMetadataResolver.metadata(for: name)
        let useCuratedMetadata = ExerciseMetadataResolver.hasCuratedMetadata(for: name)
        type = useCuratedMetadata ? metadata.type : (try container.decodeIfPresent(ExerciseType.self, forKey: .type) ?? metadata.type)
        let decodedMuscleGroup = try container.decodeIfPresent(MuscleGroup.self, forKey: .muscleGroup)
        if useCuratedMetadata {
            muscleGroup = metadata.muscleGroup
        } else if let decodedMuscleGroup, decodedMuscleGroup != .fullBody || metadata.muscleGroup == .fullBody {
            muscleGroup = decodedMuscleGroup
        } else {
            muscleGroup = metadata.muscleGroup
        }
        let decodedSystemImage = try container.decodeIfPresent(String.self, forKey: .systemImage)
        if useCuratedMetadata {
            systemImage = metadata.systemImage
        } else if let decodedSystemImage, decodedSystemImage != "dumbbell.fill" || metadata.systemImage == "dumbbell.fill" {
            systemImage = decodedSystemImage
        } else {
            systemImage = metadata.systemImage
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(section, forKey: .section)
        try container.encode(targetSets, forKey: .targetSets)
        try container.encode(targetReps, forKey: .targetReps)
        try container.encode(notes, forKey: .notes)
        try container.encode(type, forKey: .type)
        try container.encode(muscleGroup, forKey: .muscleGroup)
        try container.encode(systemImage, forKey: .systemImage)
    }
}

struct DailyAction: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var detail: String

    init(id: UUID = UUID(), title: String, detail: String) {
        self.id = id
        self.title = title
        self.detail = detail
    }
}

// MARK: - 3. LOGGING STRUCTURES

struct ExerciseLog: Identifiable, Codable, Hashable {
    let id: UUID
    let exerciseId: UUID
    let name: String
    var section: String
    var setLogs: [ExerciseSetLog]
    var type: ExerciseType
    var muscleGroup: MuscleGroup
    var systemImage: String

    var completed: Bool {
        setLogs.contains { $0.completed }
    }

    var completedSetLogs: [ExerciseSetLog] {
        setLogs.filter(\.completed)
    }

    init(template: ExerciseTemplate) {
        self.id = UUID()
        self.exerciseId = template.id
        self.name = template.name
        self.section = template.section
        self.type = template.type
        self.muscleGroup = template.muscleGroup
        self.systemImage = template.systemImage
        self.setLogs = (1...max(template.targetSets, 1)).map { setNumber in
            ExerciseSetLog(setNumber: setNumber, reps: template.targetReps)
        }
    }

    private enum CodingKeys: String, CodingKey {
        case id, exerciseId, name, section, setLogs, sets, reps, weight, type, muscleGroup, systemImage
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        exerciseId = try container.decode(UUID.self, forKey: .exerciseId)
        name = try container.decode(String.self, forKey: .name)
        section = try container.decodeIfPresent(String.self, forKey: .section) ?? "Main"
        let metadata = ExerciseMetadataResolver.metadata(for: name)
        let useCuratedMetadata = ExerciseMetadataResolver.hasCuratedMetadata(for: name)
        type = useCuratedMetadata ? metadata.type : (try container.decodeIfPresent(ExerciseType.self, forKey: .type) ?? metadata.type)
        let decodedMuscleGroup = try container.decodeIfPresent(MuscleGroup.self, forKey: .muscleGroup)
        if useCuratedMetadata {
            muscleGroup = metadata.muscleGroup
        } else if let decodedMuscleGroup, decodedMuscleGroup != .fullBody || metadata.muscleGroup == .fullBody {
            muscleGroup = decodedMuscleGroup
        } else {
            muscleGroup = metadata.muscleGroup
        }
        let decodedSystemImage = try container.decodeIfPresent(String.self, forKey: .systemImage)
        if useCuratedMetadata {
            systemImage = metadata.systemImage
        } else if let decodedSystemImage, decodedSystemImage != "dumbbell.fill" || metadata.systemImage == "dumbbell.fill" {
            systemImage = decodedSystemImage
        } else {
            systemImage = metadata.systemImage
        }

        if let setLogs = try container.decodeIfPresent([ExerciseSetLog].self, forKey: .setLogs) {
            self.setLogs = setLogs
        } else {
            let setCountText = try container.decodeIfPresent(String.self, forKey: .sets) ?? "1"
            let setCount = Int(setCountText) ?? 1
            let reps = try container.decodeIfPresent(String.self, forKey: .reps) ?? ""
            let weight = try container.decodeIfPresent(String.self, forKey: .weight) ?? ""
            self.setLogs = (1...max(setCount, 1)).map { setNumber in
                ExerciseSetLog(setNumber: setNumber, completed: true, reps: reps, weight: weight)
            }
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(exerciseId, forKey: .exerciseId)
        try container.encode(name, forKey: .name)
        try container.encode(section, forKey: .section)
        try container.encode(setLogs, forKey: .setLogs)
        try container.encode(type, forKey: .type)
        try container.encode(muscleGroup, forKey: .muscleGroup)
        try container.encode(systemImage, forKey: .systemImage)
    }
}

struct ExerciseSetLog: Identifiable, Codable, Hashable {
    let id: UUID
    let setNumber: Int
    var completed: Bool
    var reps: String
    var weight: String

    init(id: UUID = UUID(), setNumber: Int, completed: Bool = false, reps: String, weight: String = "") {
        self.id = id
        self.setNumber = setNumber
        self.completed = completed
        self.reps = reps
        self.weight = weight
    }
}

struct WorkoutSession: Identifiable, Codable, Hashable {
    let id: UUID
    let templateId: UUID?
    let date: Date
    let loggedAt: Date
    let calendarDate: String
    let workoutTitle: String
    let cycleDay: Int
    var exerciseLogs: [ExerciseLog]
    var notes: String
    /// Elapsed time captured by the workout timer when the session was
    /// finished. Optional because sessions saved before this field existed
    /// won't have one.
    var durationSeconds: Int?

    init(template: WorkoutTemplate, exerciseLogs: [ExerciseLog], notes: String, date: Date = Date(), loggedAt: Date = Date(), durationSeconds: Int? = nil) {
        self.id = UUID()
        self.templateId = template.id
        self.date = date
        self.loggedAt = loggedAt
        self.calendarDate = Self.calendarDateString(for: date)
        self.workoutTitle = template.title
        self.cycleDay = template.cycleDay
        self.exerciseLogs = exerciseLogs
        self.notes = notes
        self.durationSeconds = durationSeconds
    }

    private enum CodingKeys: String, CodingKey {
        case id, templateId, date, loggedAt, calendarDate, workoutTitle, cycleDay, exerciseLogs, notes, durationSeconds
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        templateId = try container.decodeIfPresent(UUID.self, forKey: .templateId)
        date = try container.decode(Date.self, forKey: .date)
        loggedAt = try container.decodeIfPresent(Date.self, forKey: .loggedAt) ?? date
        calendarDate = try container.decodeIfPresent(String.self, forKey: .calendarDate) ?? Self.calendarDateString(for: date)
        workoutTitle = try container.decode(String.self, forKey: .workoutTitle)
        cycleDay = try container.decode(Int.self, forKey: .cycleDay)
        exerciseLogs = try container.decode([ExerciseLog].self, forKey: .exerciseLogs)
        notes = try container.decode(String.self, forKey: .notes)
        durationSeconds = try container.decodeIfPresent(Int.self, forKey: .durationSeconds)
    }

    static func calendarDateString(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// Total volume (Σ weight × reps) across all completed sets in this
    /// session. Returns 0 for empty / unlogged sessions.
    var totalVolume: Double {
        exerciseLogs.flatMap(\.completedSetLogs).reduce(0.0) { acc, set in
            let normalized = set.weight.replacingOccurrences(of: ",", with: ".")
            let w = Double(normalized.prefix { $0.isNumber || $0 == "." }) ?? 0
            let r = Double(set.reps.components(separatedBy: CharacterSet.decimalDigits.inverted).joined()) ?? 0
            return acc + w * r
        }
    }

    /// Human-readable duration ("52 min") if the session was finished with
    /// the workout timer running; nil for legacy sessions saved before the
    /// timer value was persisted.
    var formattedDuration: String? {
        guard let s = durationSeconds, s > 0 else { return nil }
        return "\(s / 60) min"
    }
}

// MARK: - 4. BODY WEIGHT LOG

struct BodyWeightLog: Identifiable, Codable {
    let id: UUID
    let date: Date
    let calendarDate: String
    let weight: Double
    let unit: String

    init(weight: Double, unit: String, date: Date = Date()) {
        self.id = UUID()
        self.date = date
        self.calendarDate = WorkoutSession.calendarDateString(for: date)
        self.weight = weight
        self.unit = unit
    }
}

// MARK: - 5. ACTIVITY STRUCTURES

enum ActivityType: String, Codable, CaseIterable, Identifiable {
    case hike = "Hike"
    case cycling = "Cycling"
    case bouldering = "Bouldering"
    case swimming = "Swimming"
    case spinning = "Spinning"
    case yoga = "Yoga"
    case sauna = "Sauna"
    case massage = "Massage"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .hike: return "mountain.2"
        case .cycling: return "bicycle"
        case .bouldering: return "figure.climbing"
        case .swimming: return "figure.pool.swim"
        case .spinning: return "figure.indoor.cycle"
        case .yoga: return "figure.mind.and.body"
        case .sauna: return "thermometer.sun.fill"
        case .massage: return "hand.raised.fingers.spread.fill"
        }
    }

    var fields: [ActivityField] {
        switch self {
        case .hike: return [.distance, .duration, .elevationGain, .intensity]
        case .cycling: return [.distance, .duration, .averageSpeed, .elevationGain]
        case .bouldering: return [.duration, .gradeRange, .attempts, .intensity]
        case .swimming: return [.distance, .duration, .swimStyle, .intensity]
        case .spinning: return [.duration, .averageHeartRate, .calories, .intensity]
        case .yoga: return [.duration, .yogaStyle, .intensity, .notes]
        case .sauna: return [.duration, .temperature, .notes]
        case .massage: return [.duration, .massageType, .notes]
        }
    }
}

enum ActivityField: String, Codable, CaseIterable, Identifiable {
    case distance = "Distance"
    case duration = "Duration"
    case elevationGain = "Elevation Gain"
    case averageSpeed = "Average Speed"
    case gradeRange = "Grade Range"
    case attempts = "Attempts"
    case swimStyle = "Swim Style"
    case averageHeartRate = "Average Heart Rate"
    case calories = "Calories"
    case yogaStyle = "Yoga Style"
    case intensity = "Intensity"
    case notes = "Notes"
    case temperature = "Temperature"
    case massageType = "Massage Type"

    var id: String { rawValue }

    var placeholder: String {
        switch self {
        case .distance: return "km"
        case .duration: return "min"
        case .elevationGain: return "m"
        case .averageSpeed: return "km/h"
        case .gradeRange: return "V2-V4"
        case .attempts: return "problems or attempts"
        case .swimStyle: return "freestyle, mixed, open water"
        case .averageHeartRate: return "bpm"
        case .calories: return "kcal"
        case .yogaStyle: return "mobility, vinyasa, yin"
        case .intensity: return "easy, moderate, hard"
        case .notes: return "optional"
        case .temperature: return "°C"
        case .massageType: return "deep tissue, sports"
        }
    }

    var unit: String {
        switch self {
        case .distance:         return "km"
        case .duration:         return "min"
        case .elevationGain:    return "m"
        case .averageSpeed:     return "km/h"
        case .averageHeartRate: return "bpm"
        case .calories:         return "kcal"
        case .temperature:      return "°C"
        default:                return ""
        }
    }
}

struct ActivityLog: Identifiable, Codable, Hashable {
    let id: UUID
    let type: ActivityType
    let date: Date
    let loggedAt: Date
    let calendarDate: String
    var values: [ActivityField: String]

    init(type: ActivityType, date: Date, values: [ActivityField: String], loggedAt: Date = Date()) {
        self.id = UUID()
        self.type = type
        self.date = date
        self.loggedAt = loggedAt
        self.calendarDate = WorkoutSession.calendarDateString(for: date)
        self.values = values
    }

    var summary: String {
        let priority: [ActivityField]
        switch type {
        case .hike:       priority = [.distance, .elevationGain, .duration]
        case .cycling:    priority = [.distance, .duration, .elevationGain]
        case .bouldering: priority = [.gradeRange, .duration, .attempts]
        case .swimming:   priority = [.distance, .duration, .swimStyle]
        case .spinning:   priority = [.duration, .averageHeartRate, .intensity]
        case .yoga:       priority = [.yogaStyle, .duration, .intensity]
        case .sauna:      priority = [.duration, .temperature]
        case .massage:    priority = [.massageType, .duration]
        }
        return priority
            .compactMap { field -> String? in
                guard let v = values[field], !v.isEmpty else { return nil }
                let u = field.unit
                return u.isEmpty ? v : "\(v) \(u)"
            }
            .prefix(2)
            .joined(separator: " · ")
    }

    var isLowerBodyDemanding: Bool {
        switch type {
        case .hike:
            return numericValue(.distance) >= 8 || numericValue(.elevationGain) >= 500 || numericValue(.duration) >= 90 || isHardIntensity
        case .cycling:
            return numericValue(.distance) >= 30 || numericValue(.elevationGain) >= 500 || numericValue(.duration) >= 90 || isHardIntensity
        case .spinning:
            return numericValue(.duration) >= 60 || isHardIntensity
        case .bouldering:
            return numericValue(.duration) >= 90 || isHardIntensity
        case .swimming, .yoga, .sauna, .massage:
            return false
        }
    }

    private var isHardIntensity: Bool {
        values[.intensity]?.localizedCaseInsensitiveContains("hard") == true
    }

    private func numericValue(_ field: ActivityField) -> Double {
        guard let text = values[field] else { return 0 }
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        return Double(normalized.prefix { $0.isNumber || $0 == "." }) ?? 0
    }
}
