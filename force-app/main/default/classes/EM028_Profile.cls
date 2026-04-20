/**
 * @author D&A TECHNOLOGIES
 * @date Création 
 * @date Modification
 * @description Entite Manager 028 - Gestion d'objet Profile
 */
public with sharing class EM028_Profile {
    
    public static final String SI_ACHAT_BUREAU_ORDRE_PROFILE_NAME = 'SI_Achat_BureauOrdre';
    public static final String SI_COMPTABLE_PROFILE_NAME = 'SI_Achat_Comptabilité';
    public static final String SI_ACHAT_TRESORIER_PROFILE_NAME = 'SI_Achat_Trésorier';

    /**
     * @author D&A TECHNOLOGIES
     * @date Création 
     * @date Modification
     * @description
     */
    public static Profile getAdminProfile() {
        return DM028_Profile.getAdminProfile();
    }
}