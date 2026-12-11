"""Construit le prompt d'image d'un personnage à partir de sa fiche de roster.

Le guide d'AssetFurnace recommande, pour que l'étape image vers 3D réussisse, une image au rendu 3D
doux, en pose en A, mains ouvertes ; TRELLIS.2 dérive en couleurs sur les illustrations plates et
préfère photos ou rendus doucement éclairés. D'où le style demandé ici : réaliste, mais « rendu 3D ».

Le prompt est en anglais (les modèles d'image y répondent mieux). Claude rédige `outfit_en` avec le
vocabulaire de references/costumes-renaissance.md ; sans lui, on retombe sur `outfit` tel quel.
"""

GENDER_EN = {"homme": "man", "m": "man", "male": "man", "man": "man",
             "femme": "woman", "f": "woman", "female": "woman", "woman": "woman"}


def gender_en(entry):
    return GENDER_EN.get(str(entry.get("gender", "man")).strip().lower(), "person")


def build_picture_prompt(entry, hints=()):
    """Prompt de l'étape image. `hints` : consignes cumulées des revues refusées (en anglais)."""
    if entry.get("prompt_override"):
        base = entry["prompt_override"].strip()
    else:
        g = gender_en(entry)
        age = entry.get("age")
        who = f"{age}-year-old {g}" if age else g
        role = entry.get("role_en") or entry.get("role", "")
        place = entry.get("culture_en") or entry.get("culture", "")
        year = entry.get("year", "")
        cls = entry.get("class_en") or entry.get("social_class", "")
        outfit = entry.get("outfit_en") or entry.get("outfit", "")
        worn = entry.get("accessories_en") or entry.get("accessories") or []
        if isinstance(worn, str):
            worn = [worn]
        parts = [
            f"Full-body character, a {who}"
            + (f", {role}" if role else "")
            + (f", {place}" if place else "")
            + (f", around {year}" if year else "")
            + (f", {cls} class" if cls else "")
            + "."
        ]
        if entry.get("build"):
            parts.append(f"Build: {entry['build']}.")
        if entry.get("face_en") or entry.get("face"):
            parts.append(f"Face: {entry.get('face_en') or entry.get('face')}.")
        if entry.get("hair_en") or entry.get("hair"):
            parts.append(f"Hair: {entry.get('hair_en') or entry.get('hair')}.")
        if outfit:
            parts.append(f"Wearing authentic Renaissance period clothing: {outfit}.")
        if worn:
            parts.append("Worn accessories only: " + ", ".join(worn) + ".")
        base = " ".join(parts)

    style = (
        "Softly lit realistic 3D render look, standing straight in an A-pose, facing the camera, "
        "arms angled slightly away from the body, open relaxed hands with the fingers visible and "
        "separated, both feet fully visible. Garments leave the arms and legs visible and separated "
        "from the body: no floor-length skirt hiding the legs, no cloak covering the arms, nothing "
        "held in the hands. Plain light grey background, even soft lighting, no cast shadow, one "
        "single character, no base or platform. Historically accurate, realistic fabrics and skin, "
        "highly detailed. Avoid: modern clothing, zippers, sneakers, eyeglasses, text, watermark, "
        "fantasy elements."
    )
    extra = " ".join(h for h in hints if h)
    return " ".join(x for x in (base, style, extra) if x).strip()
