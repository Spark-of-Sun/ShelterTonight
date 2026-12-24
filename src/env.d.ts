/// <reference types="astro/client" />
declare namespace App {
  interface Locals {
    lang: 'en' | 'es';
    big: boolean;
    /** Demo shows sample shelters only. Live, the default, shows real shelters only. */
    demo: boolean;
    user?: import('./lib/backend').User;
    db?: any;
  }
}
