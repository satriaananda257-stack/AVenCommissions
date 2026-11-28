import { Router, RequestHandler } from "express";
import servicesController from "../../controllers/services/services.controller";
import { authenticate } from "../../config/middleware/auth.middleware";
import { uploadSingleImage } from "../../config/middleware/upload.middleware";

const router = Router();

// GET all services (public)
router.get("/", servicesController.getAllServices as RequestHandler);

// GET service by id (public)
router.get("/:id", servicesController.getServiceById as RequestHandler);

// CREATE service (artist only)
router.post("/", authenticate, uploadSingleImage, servicesController.createService as RequestHandler);

// UPDATE service (owner only)
router.patch("/:id", authenticate, uploadSingleImage, servicesController.updateService as RequestHandler);

// DELETE service (owner only)
router.delete("/:id", authenticate, servicesController.deleteService as RequestHandler);

export default router;
