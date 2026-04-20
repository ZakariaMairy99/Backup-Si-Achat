import { api, LightningElement } from 'lwc';

export default class LwcAlertTest2 extends LightningElement {
    @api title;
    @api body;
    _type = "";
    @api get type() {
        return this._type;
    }
    set type(value) {
        this._type = value;
    }

    get typeToast(){
        return "toast " + this.type;
    }

    get iconName(){
        // error, success, info, warning
        return this.type === "error" ? "action:close" : this.type === "success" ? "action:approval" : this.type === "info" ? "action:info" : this.type === "warning" ? "action:announcement" : "";
    }
}