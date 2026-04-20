import { LightningElement } from 'lwc';
import { supplier } from 'c/dataService';

export default class ProfilePage extends LightningElement {
    supplier = supplier;
}