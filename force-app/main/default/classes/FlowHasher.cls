public class FlowHasher {
    @InvocableMethod(label='Hash Text' description='Retourne le Hash SHA-256 du texte en entrée')
    public static List<String> hashString(List<String> inputs) {
        List<String> hashedOutputs = new List<String>();
        for(String input : inputs) {
            // Utilise l'algorithme SHA-256 standard
            Blob targetBlob = Blob.valueOf(input);
            Blob hash = Crypto.generateDigest('SHA-256', targetBlob);
            // Convertit en Hexadécimal pour le stockage
            hashedOutputs.add(EncodingUtil.convertToHex(hash));
        }
        return hashedOutputs;
    }
}