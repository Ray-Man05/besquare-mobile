"""
Database models for Smart Absence Management.
Matches class_diagram.md: User/Admin/Prof/Etudiant, Seance, Presence, Reclamation, Video.
"""

from datetime import datetime
from sqlalchemy import Column, Integer, String, DateTime, Boolean, ForeignKey, Text, Float
from sqlalchemy.orm import relationship, declarative_base

Base = declarative_base()


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    nom = Column(String(100), nullable=False)
    prenom = Column(String(100), nullable=False)
    email = Column(String(200), unique=True, index=True, nullable=False)
    password_hash = Column(String(255), nullable=False)
    role = Column(String(20), nullable=False)  # admin, prof, etudiant
    creation_date = Column(DateTime, default=datetime.utcnow)
    consent_version = Column(String(20), nullable=True)  # for biometric consent
    consent_date = Column(DateTime, nullable=True)

    # Relationships
    presences = relationship("Presence", back_populates="etudiant", foreign_keys="Presence.etudiant_id")
    verifications = relationship("Presence", back_populates="verifier", foreign_keys="Presence.checked_by")
    reclamations = relationship("Reclamation", back_populates="student", foreign_keys="Reclamation.student_id")
    sessions = relationship("Seance", back_populates="prof")

    def __repr__(self):
        return f"<User(id={self.id}, nom={self.nom}, prenom={self.prenom}, role={self.role})>"


class Admin(User):
    __tablename__ = "admins"

    id = Column(Integer, ForeignKey("users.id"), primary_key=True)
    __mapper_args__ = {"polymorphic_identity": "admin"}


class Prof(User):
    __tablename__ = "profs"

    id = Column(Integer, ForeignKey("users.id"), primary_key=True)
    __mapper_args__ = {"polymorphic_identity": "prof"}

    def __repr__(self):
        return f"<Prof(id={self.id}, nom={self.nom}, prenom={self.prenom})>"


class Etudiant(User):
    __tablename__ = "etudiants"

    id = Column(Integer, ForeignKey("users.id"), primary_key=True)
    groupe = Column(String(50), nullable=False)
    __mapper_args__ = {"polymorphic_identity": "etudiant"}

    def __repr__(self):
        return f"<Etudiant(id={self.id}, nom={self.nom}, prenom={self.prenom}, groupe={self.groupe})>"


class Seance(Base):
    __tablename__ = "seances"

    id = Column(Integer, primary_key=True, index=True)
    timestamp_debut = Column(DateTime, nullable=False)
    timestamp_end = Column(DateTime, nullable=True)
    finished = Column(Boolean, default=False)
    max_duration_minutes = Column(Integer, default=180)  # hard limit
    prof_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    video_id = Column(Integer, ForeignKey("videos.id"), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)

    # Relationships
    prof = relationship("Prof", back_populates="sessions")
    presences = relationship("Presence", back_populates="seance")
    reclamations = relationship("Reclamation", back_populates="seance")
    video = relationship("Video", back_populates="seance", uselist=False)

    def __repr__(self):
        return f"<Seance(id={self.id}, debut={self.timestamp_debut}, finished={self.finished})>"


class Presence(Base):
    __tablename__ = "presences"

    id = Column(Integer, primary_key=True, index=True)
    etudiant_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    seance_id = Column(Integer, ForeignKey("seances.id"), nullable=False)
    present = Column(Boolean, default=False)
    checked_by_human = Column(Boolean, default=False)
    checked_by = Column(Integer, ForeignKey("users.id"), nullable=True)
    timestamp = Column(DateTime, default=datetime.utcnow)
    method = Column(String(20), nullable=False)  # qr, face, voice, manual
    score = Column(Float, nullable=True)  # confidence score for AI methods
    model_version = Column(String(50), nullable=True)  # model version that produced the result

    # Relationships
    etudiant = relationship("User", back_populates="presences", foreign_keys=[etudiant_id])
    seance = relationship("Seance", back_populates="presences")
    verifier = relationship("User", back_populates="verifications", foreign_keys=[checked_by])

    def __repr__(self):
        return f"<Presence(id={self.id}, etudiant_id={self.etudiant_id}, seance_id={self.seance_id}, present={self.present})>"


class Reclamation(Base):
    __tablename__ = "reclamations"

    id = Column(Integer, primary_key=True, index=True)
    date_reclamation = Column(DateTime, default=datetime.utcnow)
    student_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    seance_id = Column(Integer, ForeignKey("seances.id"), nullable=False)
    text = Column(Text, nullable=False)
    raison = Column(String(200), nullable=True)
    status = Column(String(20), default="pending")  # pending, accepted, rejected
    reviewed_by = Column(Integer, ForeignKey("users.id"), nullable=True)
    reviewed_at = Column(DateTime, nullable=True)
    review_reason = Column(Text, nullable=True)

    # Relationships
    student = relationship("User", back_populates="reclamations", foreign_keys=[student_id])
    seance = relationship("Seance", back_populates="reclamations")
    reviewer = relationship("User", foreign_keys=[reviewed_by])

    def __repr__(self):
        return f"<Reclamation(id={self.id}, student_id={self.student_id}, seance_id={self.seance_id}, status={self.status})>"


class Video(Base):
    __tablename__ = "videos"

    id = Column(Integer, primary_key=True, index=True)
    seance_id = Column(Integer, ForeignKey("seances.id"), nullable=False)
    file_path = Column(String(500), nullable=False)
    type = Column(String(20), nullable=False)  # audio, video
    duration_seconds = Column(Integer, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    deleted_at = Column(DateTime, nullable=True)  # soft delete after processing

    # Relationships
    seance = relationship("Seance", back_populates="video")

    def __repr__(self):
        return f"<Video(id={self.id}, seance_id={self.seance_id}, type={self.type})>"


class FaceTemplate(Base):
    __tablename__ = "face_templates"

    id = Column(Integer, primary_key=True, index=True)
    etudiant_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    embedding = Column(Text, nullable=False)  # serialized embedding (JSON or base64)
    model = Column(String(100), nullable=False)  # model name (e.g., face_recognition, MediaPipe)
    version = Column(String(50), nullable=False)  # model version
    quality = Column(Float, nullable=True)  # capture quality score
    consent_version = Column(String(20), nullable=False)
    created_at = Column(DateTime, default=datetime.utcnow)

    def __repr__(self):
        return f"<FaceTemplate(id={self.id}, etudiant_id={self.etudiant_id}, model={self.model})>"