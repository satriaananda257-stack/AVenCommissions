import { z } from "zod";

export const updateProfileSchema = z.object({
    username: z.string().min(3).max(100).optional(),
    bio: z.string().max(500).optional(),
    portfolioUrl: z.string().max(255).optional(),
});

export const userParamSchema = z.object({
    id: z.coerce.number().int().positive(),
});
