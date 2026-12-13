import type { BadgeVariant } from '../lib/status';

export type AdminFieldOption = {
  value: string | number | boolean;
  label: string;
  disabled?: boolean;
};

export type AdminField = {
  key: string;
  label: string;
  type?: 'text' | 'textarea' | 'number' | 'date' | 'time' | 'checkbox' | 'select';
  required?: boolean;
  options?: AdminFieldOption[];
  defaultValue?: string | number | boolean | null;
  placeholder?: string;
  help?: string;
  min?: number;
  max?: number;
  step?: number;
};

export type AdminColumn = string | {
  key: string;
  label?: string;
  mono?: boolean;
  badge?: (row: Record<string, any>) => BadgeVariant;
  format?: (row: Record<string, any>) => string;
};
