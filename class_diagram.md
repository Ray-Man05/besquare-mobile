classDiagram
    User <|-- Admin
    User <|-- Prof
    User <|-- Etudiant

    Seance "1" -- "0..*" Video : has
    Etudiant "1" -- "0..*" Presence : records
    Seance "1" -- "0..*" Presence : tracks
    Prof "1" -- "0..*" Seance : conducts
    Presence "1" -- "0..*" Reclamation : may trigger
    Etudiant "1" -- "0..*" Reclamation : submits
    Seance "1" -- "0..*" Reclamation : concerns
    User "1" -- "0..*" Presence : verifies

    class User {
        +int id
        +String nom
        +String prenom
        +Date creation_date
    }

    class Admin

    class Prof

    class Etudiant {
        +String groupe
    }

    class Seance {
        +int id
        +DateTime timestamp_debut
        +DateTime timestamp_end
        +bool finished
    }

    class Video {
        +int seance_id
    }

    class Presence {
        +int etudiant_id
        +int seance_id
        +bool present
        +bool checked_by_human
    }

    class Reclamation {
        +Date date_reclamation
        +int student_id
        +int seance_id
        +String text
        +String raison
    }