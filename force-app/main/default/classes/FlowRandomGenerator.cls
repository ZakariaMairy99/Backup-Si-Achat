public class FlowRandomGenerator {
    @InvocableMethod(label='Generate Random Code' description='Génère un code PIN aléatoire à 6 chiffres')
    public static List<String> generateRandomCode(List<String> dummyInputs) {
        List<String> randomCodes = new List<String>();
        // On boucle autant de fois qu'il y a d'entrées (standard Flow)
        for(String dummy : dummyInputs) {
            // Génère un nombre entre 100000 et 999999
            Integer rand = Math.round(Math.random() * 900000) + 100000;
            randomCodes.add(String.valueOf(rand));
        }
        return randomCodes;
    }
}