export interface Cliente {
  id: number;
  nombre: string;
  telefono: string;
  correo: string;
  activo: boolean;
  creadoEn: string;
}

export interface DatosCliente {
  nombre: string;
  telefono: string;
  correo: string;
}