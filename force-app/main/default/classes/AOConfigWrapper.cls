public class AOConfigWrapper {
    public List<ConfigDoc> docs;
    public Map<String, List<ConfigSection>> sections;

    public AOConfigWrapper() {
        this.docs = new List<ConfigDoc>();
        this.sections = new Map<String, List<ConfigSection>>();
    }

    public class ConfigDoc {
        public String name;
        public String folder;
        public String description;
        public String inputType;
        public String fileType;
        public Boolean isStandard;
        public Decimal order;
        public String sectionId;
        public List<SubField> subFields;
        // NEW: Protection fields to prevent data loss 🛡️
        public String templateId;
        public String templateName;
        public String templateUrl;
    }

    public class ConfigSection {
        public String id;
        public String name;
        public Decimal order;
    }

    public class SubField {
        public String id;
        public String label;
        public String fieldType;
    }
}