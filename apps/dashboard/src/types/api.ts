export type UserRole = 'guard' | 'supervisor';
export type UserStatus = 'active' | 'suspended' | 'disabled';

export interface User {
  id: string;
  name: string;
  username: string;
  email?: string | null;
  phone?: string | null;
  role: UserRole;
  status: UserStatus;
}

export interface ApiError {
  message: string;
  code?: string;
  errors?: Record<string, string[]>;
}

export type IncidentPriorityCode = 'low' | 'medium' | 'high' | 'urgent';
export type IncidentStatus = 'submitted' | 'verified' | 'in_progress' | 'resolved' | 'closed' | 'rejected';
