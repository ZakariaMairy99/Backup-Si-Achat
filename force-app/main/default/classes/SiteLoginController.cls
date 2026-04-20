public with sharing class SiteLoginController {
    public String username { get; set; }
    public String password { get; set; }

    public SiteLoginController() {}

    public PageReference login() {
        // Minimal stub: rely on platform authentication or redirect to SiteLogin
        PageReference pr = Page.SiteLogin;
        pr.setRedirect(true);
        return pr;
    }

    public PageReference logout() {
        // simple placeholder
        PageReference pr = new PageReference('/secur/logout.jsp');
        pr.setRedirect(true);
        return pr;
    }
}